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
	_profile = {"name": clean_name(SafeRead.text(saved, "name", "", 64)), "avatar": SafeRead.one_of(saved, "avatar", AVATARS, AVATARS[0])}
	var state := store.load_dict(STATE_KEY)
	_state = {"last_backup": SafeRead.int_in(state, "last_backup", 0, 0, 1 << 40), "last_hash": SafeRead.text(state, "last_hash", "", 64)}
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


## Unix time of the last good backup, or 0.
func last_backup() -> int:
	return _state.last_backup


## At start-up: picks up a saved session.
func start() -> void:
	if not configured():
		return
	await _gateway.restore()
	changed.emit()


# ---------- signing in ----------

## Makes an account, then backs this phone's progress up to it.
func create_account(email_address: String, password: String, name: String) -> NetReply:
	var cleaned := clean_name(name)
	if cleaned == "":
		return NetReply.refused("Pick a name for your village keeper.")
	busy = true
	var reply := await _gateway.sign_up(email_address, password, cleaned)
	if reply.ok():
		_set_profile(cleaned, _profile.avatar)
		await _gateway.store_profile(cleaned, _profile.avatar)
		await back_up()
	busy = false
	changed.emit()
	return reply


func sign_in(email_address: String, password: String) -> NetReply:
	busy = true
	var reply := await _gateway.sign_in(email_address, password)
	if reply.ok():
		reply = await _after_sign_in()
	busy = false
	changed.emit()
	return reply


func send_code(email_address: String) -> NetReply:
	busy = true
	var reply := await _gateway.send_code(email_address)
	busy = false
	return reply


func verify_code(email_address: String, code: String) -> NetReply:
	busy = true
	var reply := await _gateway.verify_code(email_address, code)
	if reply.ok():
		reply = await _after_sign_in()
	busy = false
	changed.emit()
	return reply


## Signs out; this phone keeps its progress and plays on as a guest.
func sign_out() -> void:
	if signed_in():
		await back_up_if_changed()
	await _gateway.sign_out()
	pending = {}
	changed.emit()


## Deletes the account (and its cloud save and profile). This phone keeps
## its village and plays on as a guest.
func delete_account() -> NetReply:
	busy = true
	var reply := await _gateway.delete_account()
	busy = false
	if reply.ok():
		_state = {"last_backup": 0, "last_hash": ""}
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
		_state = {"last_backup": _clock.now_unix(), "last_hash": digest}
		_store.save_dict(STATE_KEY, _state)
		changed.emit()
	return reply


## A quiet backup after play (screen changes, the app going to the background).
func back_up_if_changed() -> void:
	if busy or not signed_in() or not pending.is_empty():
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
	_state = {"last_backup": _clock.now_unix(), "last_hash": JSON.stringify(keys).sha256_text()}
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

func set_profile(name: String, avatar_id: String) -> NetReply:
	var cleaned := clean_name(name)
	if cleaned == "":
		return NetReply.refused("Pick a name for your village keeper.")
	_set_profile(cleaned, avatar_id)
	changed.emit()
	if not signed_in():
		return NetReply.success()
	return await _gateway.store_profile(_profile.name, _profile.avatar)


func _set_profile(name: String, avatar_id: String) -> void:
	_profile = {"name": name if name != "" else _profile.name, "avatar": avatar_id if AVATARS.has(avatar_id) else _profile.avatar}
	_store.save_dict(PROFILE_KEY, _profile)


## A display name: trimmed, control characters dropped, at most MAX_NAME.
static func clean_name(name: String) -> String:
	var out := ""
	for i in name.length():
		var code := name.unicode_at(i)
		if code >= 32 and code != 127:
			out += name[i]
	return out.strip_edges().left(MAX_NAME).strip_edges()
