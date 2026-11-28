class_name Invites
extends RefCounted
## Invite friends: every account has an invite code. A friend who joins with
## it and solves a few levels earns both players hint lamps. The server
## decides every reward (supabase/migrations: invites): this class asks, then
## adds to the wallet what the server hands over, once.
##
## A guest can enter a code before having an account: it waits on the phone
## and is used as soon as they sign up or in. The friend's welcome gift is
## taken once per phone, so one phone can't collect it again and again with
## new accounts. Everything from the server is untrusted and range-checked.

signal changed
## Lamps arrived: [{"amount": int, "reason": String, "friend": String}].
signal gifted(gifts: Array)

const KEY := "invites"
const ALPHABET := "23456789ABCDEFGHJKLMNPQRSTUVWXYZ"
const CODE_LENGTH := 6
const FRIEND_JOINED := "friend_joined"
const JOINED_WITH_CODE := "joined_with_code"
const RESULTS := ["joined", "unknown", "own", "already", "too_late", "full", "slow"]
const FRIEND_RESULTS := ["added", "unknown", "own", "already", "full", "slow"]
## Background checks for waiting lamps happen at most this often (seconds).
const COLLECT_EVERY := 120
const MAX_GIFT := 1000
const MAX_GIFTS := 50
const MAX_UNSEEN := 20
## What the server ships with, shown until it answers.
const DEFAULT_RULES := {"inviter_lamps": 20, "friend_lamps": 20, "max_friends": 20, "solves_needed": 5}

## The last answer of my_invite(), checked: code, friends, waiting, the rules,
## joined, joined_paid, can_join. {} until the server has answered once.
var info := {}

var _gateway: AccountGateway
var _store: KeyValueStore
var _clock: Clock
var _wallet: Wallet
var _state := {}
var _busy := false
var _last_collect := -COLLECT_EVERY
var _last_result := ""


func _init(gateway: AccountGateway, store: KeyValueStore, clock: Clock, wallet: Wallet) -> void:
	_gateway = gateway
	_store = store
	_clock = clock
	_wallet = wallet
	var saved := store.load_dict(KEY)
	var pending := SafeRead.text(saved, "pending", "", CODE_LENGTH)
	var code := SafeRead.text(saved, "code", "", CODE_LENGTH)
	_state = {
		"pending": pending if is_code(pending) else "",
		"code": code if is_code(code) else "",
		"gift_taken": SafeRead.bool_of(saved, "gift_taken", false),
		"unseen": _checked_gifts(saved.get("unseen"), MAX_UNSEEN),
	}


func configured() -> bool:
	return _gateway.configured()


func signed_in() -> bool:
	return not _gateway.user().is_empty()


## This player's invite code ("" until the server has made one).
func my_code() -> String:
	return _state.code


## A code entered as a guest, waiting for an account.
func pending_code() -> String:
	return _state.pending


## The reward rules: the server's when it has answered, else the defaults.
func rules() -> Dictionary:
	var out := DEFAULT_RULES.duplicate()
	for key in DEFAULT_RULES:
		if info.has(key):
			out[key] = info[key]
	return out


## Asks the server for this player's code and how their invites stand.
func refresh() -> NetReply:
	if not signed_in():
		return NetReply.refused("Sign in to get your invite code.")
	var reply := await _gateway.my_invite()
	if not reply.ok() or not reply.data is Dictionary:
		return reply
	var data: Dictionary = reply.data
	var code := SafeRead.text(data, "code", "", CODE_LENGTH)
	info = {
		"code": code if is_code(code) else "",
		"friends": SafeRead.int_in(data, "friends", 0, 0, 100_000),
		"waiting": SafeRead.int_in(data, "waiting", 0, 0, 100_000),
		"inviter_lamps": SafeRead.int_in(data, "inviter_lamps", DEFAULT_RULES.inviter_lamps, 0, 200),
		"friend_lamps": SafeRead.int_in(data, "friend_lamps", DEFAULT_RULES.friend_lamps, 0, 200),
		"max_friends": SafeRead.int_in(data, "max_friends", DEFAULT_RULES.max_friends, 0, 1000),
		"solves_needed": SafeRead.int_in(data, "solves_needed", DEFAULT_RULES.solves_needed, 0, 1000),
		"joined": SafeRead.bool_of(data, "joined", false),
		"joined_paid": SafeRead.bool_of(data, "joined_paid", false),
		"can_join": SafeRead.bool_of(data, "can_join", false),
	}
	if info.code != "" and info.code != _state.code:
		_state.code = info.code
		_save()
	changed.emit()
	return NetReply.success(info)


## Enters a friend's code (typed, or a whole pasted message). A guest's code
## waits for an account: data {"pending": true}. Signed in: data {"paid":
## bool} once joined; a player who can't join any more (already joined, or
## an older account) adds them as a friend instead: data {"friend": name}.
func enter(text: String) -> NetReply:
	var code := find_code(text)
	if code == "":
		return NetReply.refused("That isn't an invite code. Codes have 6 letters and numbers, like K7P2QX.")
	if not configured():
		return NetReply.unavailable("Invite codes open with accounts in a coming update.")
	if code == _state.code:
		return NetReply.refused(_message("own"))
	if not signed_in():
		_state.pending = code
		_save()
		changed.emit()
		return NetReply.success({"pending": true})
	var reply := await _redeem(code)
	if reply.ok() or not _last_result in ["already", "too_late"]:
		return reply
	var added := await _gateway.add_friend(code)
	if not added.ok() or not added.data is Dictionary:
		return added
	var result := SafeRead.one_of(added.data, "result", FRIEND_RESULTS, "unknown")
	var friend := Account.clean_name(SafeRead.text(added.data, "name", "", 64))
	if result == "added" or result == "already":
		return NetReply.success({"friend": friend if friend != "" else "your friend", "new": result == "added"})
	return NetReply.refused("That friend list is full." if result == "full" else _message(result))


## A code that came inside a friend's challenge: kept for later, quietly,
## unless this player has already joined or has a code waiting.
func remember(code: String) -> void:
	if not is_code(code) or code == _state.code or _state.pending != "" or info.get("joined", false):
		return
	_state.pending = code
	_save()


## The account changed (signed in or out, a backup landed): uses a waiting
## code, then picks up any lamps the server holds (at most every couple of
## minutes, since this runs after every backup).
func on_account() -> void:
	if _busy or not configured() or not signed_in():
		return
	if _state.pending != "":
		await _redeem(_state.pending)
	if _clock.now_unix() - _last_collect >= COLLECT_EVERY:
		await collect()


## Takes the lamps waiting on the server and adds them to the wallet. The
## server hands each gift over only once.
func collect() -> NetReply:
	if _busy or not signed_in():
		return NetReply.success({"lamps": 0})
	_busy = true
	_last_collect = _clock.now_unix()
	var reply := await _gateway.collect_gifts()
	_busy = false
	if not reply.ok() or not reply.data is Dictionary:
		return reply
	var given: Array = []
	var total := 0
	for gift: Dictionary in _checked_gifts(reply.data.get("gifts"), MAX_GIFTS):
		if gift.reason == JOINED_WITH_CODE:
			if _state.gift_taken:
				continue  # this phone already had a welcome gift
			_state.gift_taken = true
		total += gift.amount
		given.append(gift)
	if not given.is_empty():
		_wallet.earn_lamps(total)
		var unseen: Array = _state.unseen
		unseen.append_array(given)
		_state.unseen = unseen.slice(maxi(0, unseen.size() - MAX_UNSEEN))
		_save()
		gifted.emit(given)
		changed.emit()
	return NetReply.success({"lamps": total})


## Gifts not yet shown to the player; showing them clears the list.
func take_unseen() -> Array:
	var unseen: Array = _state.unseen
	if unseen.is_empty():
		return []
	_state.unseen = []
	_save()
	return unseen


func _redeem(code: String) -> NetReply:
	_last_result = ""
	_busy = true
	var reply := await _gateway.redeem_invite(code)
	_busy = false
	if reply.status == NetReply.UNAVAILABLE:
		return reply  # offline: the code keeps waiting
	if _state.pending != "":
		_state.pending = ""
		_save()
	if not reply.ok() or not reply.data is Dictionary:
		changed.emit()
		return reply
	var result := SafeRead.one_of(reply.data, "result", RESULTS, "unknown")
	_last_result = result
	if result != "joined":
		changed.emit()
		return NetReply.refused(_message(result))
	var paid := SafeRead.bool_of(reply.data, "paid", false)
	info["joined"] = true
	info["joined_paid"] = paid
	if paid:
		await collect()
	changed.emit()
	return NetReply.success({"paid": paid})


func _message(result: String) -> String:
	match result:
		"own":
			return "That's your own code. Share it with a friend instead!"
		"already":
			return "This account has already used a friend's code."
		"too_late":
			return "Friend codes work in the first two weeks of a new account."
		"full":
			return "That friend has invited all the friends they can."
		"slow":
			return "That's a lot of wrong codes today. Please try again tomorrow."
	return "Nobody has that code. Check it and try again."


func _save() -> void:
	_store.save_dict(KEY, _state)


## Gifts as the server (or the save) lists them, keeping only good ones.
static func _checked_gifts(value: Variant, limit: int) -> Array:
	var out: Array = []
	if not value is Array:
		return out
	for item: Variant in value:
		if out.size() >= limit:
			break
		if not item is Dictionary:
			continue
		var amount := SafeRead.int_in(item, "amount", 0, 0, MAX_GIFT)
		var reason := SafeRead.one_of(item, "reason", [FRIEND_JOINED, JOINED_WITH_CODE], "")
		if amount > 0 and reason != "":
			out.append({"amount": amount, "reason": reason, "friend": Account.clean_name(SafeRead.text(item, "friend", "", 64))})
	return out


## True for a well-formed invite code (6 of ALPHABET: no 0/O or 1/I).
static func is_code(text: String) -> bool:
	if text.length() != CODE_LENGTH:
		return false
	for i in CODE_LENGTH:
		if not ALPHABET.contains(text[i]):
			return false
	return true


## The invite code in what a player typed or pasted: the code itself (any
## case, spaces or dashes), or "code K7P2QX" inside a longer message. "" if none.
static func find_code(text: String) -> String:
	var upper := text.left(2000).to_upper()
	var bare := upper.strip_edges().replace(" ", "").replace("-", "")
	if is_code(bare):
		return bare
	var hit := RegEx.create_from_string("CODE\\W{0,3}([2-9A-HJ-NP-Z]{6})(?![A-Z0-9])").search(upper)
	return hit.get_string(1) if hit != null else ""
