class_name Account
extends RefCounted
## The player's optional account (guest first): sign up or in, back the save
## up to the cloud, bring it back on a new phone, and the profile (a name and
## a panda avatar). Guests stay fully offline; nothing leaves the phone until
## the player makes an account.
##
## The backup is a snapshot of the save keys the composition root lists
## (progress, wallet, village, settings...). A snapshot coming back from the
## server is untrusted: only those keys, only dictionaries, size-capped, and
## every service still reads its own key through SafeRead when it reloads.

## Accounts need only an email: the player is in at once and verifies the
## email later (a 6-digit code), which also is how they sign in on a new phone.
##
## Something about the account changed (signed in or out, profile, backup).
signal changed
## A cloud save was written into the store: the services must reload.
signal restored

const PROFILE_KEY := "profile"
const STATE_KEY := "account"
const SNAPSHOT_VERSION := 1
## A snapshot bigger than this (as JSON) is refused both ways.
const MAX_SNAPSHOT_CHARS := 256 * 1024
const MAX_NAME := 20
## The avatars: a red panda dressed for each district.
const AVATARS := ["village", "observatory", "lantern_garden", "woods", "dragon_roost"]
## The refusal when signing up with an email that already has an account.
const EMAIL_TAKEN := "This email already has an account. Sign in with a code instead."
## Usernames are unique (ignoring case): 3 to 20 letters, numbers or _.
const NAME_MIN := 3
const NAME_TAKEN := "That username is taken. Try another one."
const NAME_RULE := "Use 3 to 20 letters, numbers or _ (no spaces)."
## The server is reachable but doesn't have the usernames step yet.
const SERVER_NOT_READY := "Sign-up isn't open yet: the game's server needs an update. You can start offline for now."
## Titles a player can earn, by id: shown by their name on friends' boards.
const TITLES := {"village_keeper": "Village Keeper"}

## When signing in finds progress both on the phone and in the cloud, the
## player chooses which to keep: `pending` holds both summaries until then.
var pending := {}
var busy := false

var _gateway: AccountGateway
var _store: KeyValueStore
var _clock: Clock
var _keys: PackedStringArray
var _summary: Callable
var _profile := {}
var _state := {}


## `keys`: the save keys to back up. `summary() -> {"solved": int, "acorns": int}`
## describes the local progress (to compare with the cloud's).
func _init(gateway: AccountGateway, store: KeyValueStore, clock: Clock, keys: PackedStringArray, summary: Callable) -> void:
	_gateway = gateway
	_store = store
	_clock = clock
	_keys = keys
	_summary = summary
	var saved := store.load_dict(PROFILE_KEY)
	_profile = {"name": clean_name(SafeRead.text(saved, "name", "", 64)), "avatar": SafeRead.one_of(saved, "avatar", AVATARS, AVATARS[0]), "title": SafeRead.one_of(saved, "title", [""] + TITLES.keys(), "")}
	var state := store.load_dict(STATE_KEY)
	_state = {"last_backup": SafeRead.int_in(state, "last_backup", 0, 0, 1 << 40), "last_hash": SafeRead.text(state, "last_hash", "", 64), "verified": SafeRead.bool_of(state, "verified", false), "last_solved": SafeRead.int_in(state, "last_solved", 0, 0, 100000)}
	# A method, not a lambda: a lambda would hold this object and leak the pair.
	_gateway.user_changed.connect(_on_user_changed)


func _on_user_changed(_who: Dictionary) -> void:
	changed.emit()


func configured() -> bool:
	return _gateway.configured()


func signed_in() -> bool:
	return not _gateway.user().is_empty()


func email() -> String:
	return str(_gateway.user().get("email", ""))


func profile_name() -> String:
	return _profile.name


func avatar() -> String:
	return _profile.avatar


## Whether the signed-in player has verified their email (as last heard
## from the server).
func email_verified() -> bool:
	return signed_in() and _state.verified


## Unix time of the last good backup, or 0.
func last_backup() -> int:
	return _state.last_backup


## At start-up: picks up a saved session.
func start() -> void:
	if not configured():
		return
	await _gateway.restore()
	if signed_in():
		await _refresh_verified()
	changed.emit()


# ---------- signing in ----------

## Makes an account from an email and a keeper name, then backs this
## phone's progress up to it. The email is verified later.
## The username is checked first, so no account is made with a taken one.
## If someone takes it in the same moment, the account is made but the
## reply is NAME_TAKEN: the player picks another and `set_profile` saves it.
func create_account(email_address: String, name: String, avatar_id := "") -> NetReply:
	var cleaned := clean_name(name)
	var problem := username_problem(cleaned)
	if problem != "":
		return NetReply.refused(problem)
	busy = true
	var free := await check_username(cleaned)
	if not free.ok() or not free.data.available:
		busy = false
		return free if not free.ok() else NetReply.refused(NAME_TAKEN)
	_set_profile(cleaned, avatar_id if avatar_id != "" else _profile.avatar)
	var reply := await _gateway.sign_up(email_address, cleaned)
	if reply.ok() and signed_in():
		_set_verified(false)
		var stored := await _gateway.store_profile(cleaned, _profile.avatar, _profile.title)
		if not stored.ok():
			reply = stored
		await back_up()
	busy = false
	changed.emit()
	return reply


## Whether `name` can be a username: data {"available": bool}. A name that
## breaks the rule is refused without asking the server.
func check_username(name: String) -> NetReply:
	var problem := username_problem(clean_name(name))
	if problem != "":
		return NetReply.refused(problem)
	var reply := await _gateway.username_available(clean_name(name))
	if reply.ok() and not (reply.data is Dictionary and reply.data.get("available") is bool):
		return NetReply.unavailable()
	return reply


## Emails a 6-digit code: to sign in, or (signed in) to verify the email.
func send_code(email_address: String) -> NetReply:
	busy = true
	var reply := await _gateway.send_code(email_address)
	busy = false
	return reply


## Signs in with an emailed code. Getting the code proves the email, so
## this also verifies it.
func verify_code(email_address: String, code: String) -> NetReply:
	busy = true
	var reply := await _gateway.verify_code(email_address, code)
	if reply.ok():
		await _confirm_email()
		reply = await _after_sign_in()
	busy = false
	changed.emit()
	return reply


## The signed-in player verifies their email with the code sent to it.
func verify_email(code: String) -> NetReply:
	if not signed_in():
		return NetReply.refused("Sign in to verify your email.")
	busy = true
	var who := _gateway.user()
	var reply := await _gateway.verify_code(email(), code)
	if reply.ok() and _gateway.user().get("id", "") != who.get("id", ""):
		reply = NetReply.refused("That code is for a different account.")
	elif reply.ok():
		reply = await _confirm_email()
		if reply.ok() and not _state.verified:
			reply = NetReply.refused("That didn't verify your email. Please try again.")
	busy = false
	changed.emit()
	return reply


func _confirm_email() -> NetReply:
	var reply := await _gateway.confirm_email()
	if reply.ok() and reply.data is Dictionary:
		_set_verified(reply.data.get("verified") is bool and reply.data.verified)
	return reply


func _refresh_verified() -> void:
	var reply := await _gateway.email_verified()
	if reply.ok() and reply.data is Dictionary:
		_set_verified(reply.data.get("verified") is bool and reply.data.verified)


func _set_verified(on: bool) -> void:
	_state.verified = on
	_store.save_dict(STATE_KEY, _state)


## Signs out; this phone keeps its progress and plays on as a guest.
func sign_out() -> void:
	if signed_in():
		await back_up_if_changed()
	await _gateway.sign_out()
	pending = {}
	_set_verified(false)
	changed.emit()


## Deletes the account (and its cloud save and profile). This phone keeps
## its village and plays on as a guest.
func delete_account() -> NetReply:
	busy = true
	var reply := await _gateway.delete_account()
	busy = false
	if reply.ok():
		_state = {"last_backup": 0, "last_hash": "", "verified": false, "last_solved": 0}
		_store.save_dict(STATE_KEY, _state)
		pending = {}
	changed.emit()
	return reply


## After a sign-in: bring the cloud save down, push this phone's up, or ask.
## data {"choice": true} when the player has to pick (see `pending`).
func _after_sign_in() -> NetReply:
	var remote := await _gateway.load_profile()
	if remote.ok() and remote.data is Dictionary:
		_set_profile(clean_name(remote.data.get("name", "")), remote.data.get("avatar", ""))
	elif remote.ok() and _profile.name != "":
		# The account has no profile yet: give it this phone's.
		await _gateway.store_profile(_profile.name, _profile.avatar, _profile.title)
	var cloud := await _gateway.load_save()
	if not cloud.ok():
		return cloud
	var local: Dictionary = _summary.call()
	if cloud.data == null:
		await back_up()
		return NetReply.success({})
	var save: Dictionary = cloud.data.save
	var theirs := summary_of(save)
	if int(local.get("solved", 0)) == 0:
		return _restore(save)
	if int(theirs.get("solved", 0)) == 0:
		await back_up()
		return NetReply.success({})
	pending = {"save": save, "phone": local, "cloud": theirs}
	return NetReply.success({"choice": true})


## The player chose this phone's progress: it replaces the cloud copy.
func keep_phone() -> NetReply:
	pending = {}
	var reply := await back_up(true)
	changed.emit()
	return reply


## The player chose the cloud's progress: it replaces this phone's.
func use_cloud() -> NetReply:
	if pending.is_empty():
		return NetReply.refused("Nothing to restore.")
	var save: Dictionary = pending.save
	pending = {}
	var reply := _restore(save)
	changed.emit()
	return reply


# ---------- backup ----------

## The save as one dictionary: every listed key, plus a summary.
func snapshot() -> Dictionary:
	var keys := {}
	for key in _keys:
		keys[key] = _store.load_dict(key)
	return {"version": SNAPSHOT_VERSION, "saved_at": _clock.now_unix(), "summary": _summary.call(), "keys": keys}


## Uploads the snapshot (unless it hasn't changed since the last upload).
func back_up(force := false) -> NetReply:
	if not signed_in():
		return NetReply.refused("Sign in to back up.")
	var save := snapshot()
	var keys_json := JSON.stringify(save.keys)
	if keys_json.length() > MAX_SNAPSHOT_CHARS:
		return NetReply.refused("This save is too big to back up.")
	var digest := keys_json.sha256_text()
	if not force and digest == _state.last_hash:
		return NetReply.success()
	var reply := await _gateway.store_save(save, int(save.summary.get("solved", 0)))
	if reply.ok():
		_state.last_backup = _clock.now_unix()
		_state.last_hash = digest
		_state.last_solved = _solved_in(save)
		_store.save_dict(STATE_KEY, _state)
		changed.emit()
	return reply


## A quiet backup after play (screen changes, the app going to the background).
## It never replaces the cloud copy with a save that has fewer solved puzzles
## (a damaged or reset save on this phone); only "Back up now" can do that.
func back_up_if_changed() -> void:
	if busy or not signed_in() or not pending.is_empty():
		return
	if int(_summary.call().get("solved", 0)) < int(_state.get("last_solved", 0)):
		return
	busy = true
	await back_up()
	busy = false


## Writes a cloud save into the store, keeping only the listed keys.
func _restore(save: Dictionary) -> NetReply:
	var keys: Variant = save.get("keys")
	if not keys is Dictionary or JSON.stringify(keys).length() > MAX_SNAPSHOT_CHARS:
		return NetReply.refused("That backup can't be read.")
	for key in _keys:
		var value: Variant = keys.get(key)
		if value is Dictionary:
			_store.save_dict(key, value)
	_state.last_backup = _clock.now_unix()
	_state.last_hash = JSON.stringify(keys).sha256_text()
	_state.last_solved = _solved_in(save)
	_store.save_dict(STATE_KEY, _state)
	restored.emit()
	return NetReply.success({"restored": true})


## {"solved", "acorns"} as a backup reports them (untrusted, so range-checked).
static func summary_of(save: Dictionary) -> Dictionary:
	var summary: Variant = save.get("summary")
	if not summary is Dictionary:
		return {"solved": 0, "acorns": 0}
	return {"solved": SafeRead.int_in(summary, "solved", 0, 0, 100000), "acorns": SafeRead.int_in(summary, "acorns", 0, 0, 100000000)}


# ---------- profile ----------

## Signed in, the server must accept the name (unique, the rule) before the
## phone keeps it.
func set_profile(name: String, avatar_id: String) -> NetReply:
	var cleaned := clean_name(name)
	var problem := username_problem(cleaned)
	if problem != "":
		return NetReply.refused(problem)
	if signed_in():
		var reply := await _gateway.store_profile(cleaned, avatar_id if AVATARS.has(avatar_id) else _profile.avatar, _profile.title)
		if not reply.ok():
			return reply
	_set_profile(cleaned, avatar_id)
	changed.emit()
	return NetReply.success()


## The title id the player has earned, or "".
func title() -> String:
	return _profile.title


## Earns a title (an id in TITLES): kept on the phone, and sent with the
## profile when signed in (quietly; a failure is retried with the next
## profile save).
func earn_title(title_id: String) -> void:
	if not TITLES.has(title_id) or _profile.title == title_id:
		return
	_profile.title = title_id
	_store.save_dict(PROFILE_KEY, _profile)
	changed.emit()
	if signed_in() and _profile.name != "":
		await _gateway.store_profile(_profile.name, _profile.avatar, _profile.title)


func _set_profile(name: String, avatar_id: String) -> void:
	_profile = {"name": name if name != "" else _profile.name, "avatar": avatar_id if AVATARS.has(avatar_id) else _profile.avatar, "title": _profile.get("title", "")}
	_store.save_dict(PROFILE_KEY, _profile)


## What's wrong with `name` as a username, or "" when it's fine: 3 to 20
## letters, numbers or underscores (the server checks the same).
static func username_problem(name: String) -> String:
	if name.length() < NAME_MIN or name.length() > MAX_NAME:
		return NAME_RULE
	for i in name.length():
		var c := name.unicode_at(i)
		var ok := (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c == 95
		if not ok:
			return NAME_RULE
	return ""


## A display name: trimmed, at most MAX_NAME, without the characters the
## server refuses (control, soft hyphen, zero-width and direction marks that
## could disguise a name).
static func clean_name(name: String) -> String:
	var out := ""
	for i in name.length():
		if not hidden_char(name.unicode_at(i)):
			out += name[i]
	return out.strip_edges().left(MAX_NAME).strip_edges()


static func hidden_char(code: int) -> bool:
	return code < 32 or (code >= 0x7F and code <= 0x9F) or code == 0xAD \
		or (code >= 0x200B and code <= 0x200F) or (code >= 0x2028 and code <= 0x202E) \
		or (code >= 0x2060 and code <= 0x206F) or code == 0xFEFF


## The solved count a snapshot's summary reports (0 when it has none).
static func _solved_in(save: Dictionary) -> int:
	var summary: Variant = save.get("summary")
	return SafeRead.int_in(summary, "solved", 0, 0, 100000) if summary is Dictionary else 0
