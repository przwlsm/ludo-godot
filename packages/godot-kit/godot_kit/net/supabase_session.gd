class_name SupabaseSession
extends RefCounted
## A player's Supabase Auth session: create an account with email and
## password, sign in with a password or a 6-digit code sent by email (works
## without deep links), change the password, sign other phones out, sign
## out. The session is saved through the
## KeyValueStore so the player stays signed in, and the access token is
## refreshed shortly before it expires. Every call returns a NetReply.

signal user_changed(user: Dictionary)
signal _refresh_done

const KEY := "session"
## Refresh when the token has less than this many seconds left.
const REFRESH_MARGIN := 60
const MAX_EMAIL := 254
const MIN_PASSWORD := 8

var _client: SupabaseClient
var _store: KeyValueStore
var _clock: Clock
## {access_token, refresh_token, expires_at, user: {id, email}}.
var _session := {}
var _refreshing := false


func _init(client: SupabaseClient, store: KeyValueStore, clock: Clock) -> void:
	_client = client
	_store = store
	_clock = clock
	var saved := store.load_dict(KEY)
	var refresh: Variant = saved.get("refresh_token", "")
	var who := user_of(saved.get("user", {}))
	if refresh is String and refresh != "" and not who.is_empty():
		_session = {
			"access_token": str(saved.get("access_token", "")),
			"refresh_token": refresh,
			"expires_at": SafeRead.int_in(saved, "expires_at", 0, 0, 1 << 40),
			"user": who,
		}


## {id, email} of the signed-in player, or {} when nobody is.
func user() -> Dictionary:
	return _session.get("user", {})


func signed_in() -> bool:
	return not user().is_empty()


## Picks up the saved session, refreshing its token if needed.
func restore() -> NetReply:
	if _session.is_empty():
		return NetReply.success({})
	if _expiring():
		return await _refresh()
	return NetReply.success(user())


## Creates an account. `data` is stored as the user's metadata (a display
## name). The project may ask to confirm the email first; then no session
## comes back and the reply says so.
func sign_up(email: String, password: String, data := {}) -> NetReply:
	var problem := check(email, password)
	if problem != "":
		return NetReply.refused(problem)
	var reply := await _session_call("/auth/v1/signup", {"email": email.strip_edges(), "password": password, "data": data})
	if reply.ok() and not signed_in():
		return NetReply.refused("Check your email to confirm your account, then sign in.")
	return reply


func sign_in(email: String, password: String) -> NetReply:
	if email.strip_edges() == "" or password == "":
		return NetReply.refused("Enter your email and password.")
	return await _session_call("/auth/v1/token?grant_type=password", {"email": email.strip_edges(), "password": password})


## Emails a 6-digit sign-in code to an existing account.
func send_code(email: String) -> NetReply:
	if not is_email(email):
		return NetReply.refused("That email address doesn't look right.")
	var answer: Dictionary = await _client.send(HTTPClient.METHOD_POST, "/auth/v1/otp", {"email": email.strip_edges(), "create_user": false})
	return NetReply.success() if answer.status == 200 else _failure(answer)


## Signs in with the code from send_code.
func verify_code(email: String, code: String) -> NetReply:
	var digits := code.strip_edges().replace(" ", "")
	if not digits.is_valid_int() or digits.length() < 6 or digits.length() > 10:
		return NetReply.refused("Enter the code from the email.")
	return await _session_call("/auth/v1/verify", {"type": "email", "email": email.strip_edges(), "token": digits})


## Sets a new password for the signed-in player.
func set_password(password: String) -> NetReply:
	if password.length() < MIN_PASSWORD:
		return NetReply.refused("Use a password of at least %d characters." % MIN_PASSWORD)
	var token: String = await access_token()
	if token == "":
		return NetReply.refused("Please sign in again.")
	var answer: Dictionary = await _client.send(HTTPClient.METHOD_PUT, "/auth/v1/user", {"password": password}, token)
	return NetReply.success() if answer.get("status", 0) == 200 else _failure(answer)


## Ends every other login of this account (other phones); this one stays.
func sign_out_others() -> NetReply:
	var token: String = await access_token()
	if token == "":
		return NetReply.refused("Please sign in again.")
	var answer: Dictionary = await _client.send(HTTPClient.METHOD_POST, "/auth/v1/logout?scope=others", null, token)
	var status: int = answer.get("status", 0)
	return NetReply.success() if status >= 200 and status < 300 else _failure(answer)


func sign_out() -> NetReply:
	var token: String = _session.get("access_token", "")
	if token != "":
		await _client.send(HTTPClient.METHOD_POST, "/auth/v1/logout", null, token)
	_set_session({})
	return NetReply.success()


## A valid access token for server calls ("" when signed out). Only one
## refresh runs at a time and other callers wait for it: two refreshes with
## the same refresh token can make the server end the login.
func access_token() -> String:
	if _session.is_empty():
		return ""
	if _expiring():
		if _refreshing:
			await _refresh_done
		else:
			_refreshing = true
			await _refresh()
			_refreshing = false
			_refresh_done.emit()
	return _session.get("access_token", "")


## "" when the email and password are acceptable, else what is wrong.
static func check(email: String, password: String) -> String:
	if not is_email(email):
		return "That email address doesn't look right."
	if password.length() < MIN_PASSWORD:
		return "Use a password of at least %d characters." % MIN_PASSWORD
	return ""


static func is_email(email: String) -> bool:
	var text := email.strip_edges()
	var at := text.find("@")
	return text.length() <= MAX_EMAIL and at > 0 and at == text.rfind("@") and text.find(".", at) > at + 1 and not text.ends_with(".") and not text.contains(" ")


func _expiring() -> bool:
	return int(_session.get("expires_at", 0)) - _clock.now_unix() < REFRESH_MARGIN


func _refresh() -> NetReply:
	var refresh_token: String = _session.get("refresh_token", "")
	if refresh_token == "":
		return NetReply.refused("Please sign in again.")
	var reply := await _session_call("/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh_token})
	if reply.status == NetReply.REFUSED:
		_set_session({})  # the server no longer accepts this login
	return reply


## A call that answers with a session; adopts it.
func _session_call(path: String, body: Dictionary) -> NetReply:
	var answer: Dictionary = await _client.send(HTTPClient.METHOD_POST, path, body)
	if answer.get("status", 0) != 200 or not answer.get("body") is Dictionary:
		return _failure(answer)
	var data: Dictionary = answer.body
	var token: Variant = data.get("access_token", "")
	if not token is String or token == "":
		return NetReply.success({})  # registered; confirm the email first
	var expires_at := _clock.now_unix() + SafeRead.int_in(data, "expires_in", 3600, 60, 86400)
	var who := user_of(data.get("user", {}))
	if who.is_empty():
		return NetReply.unavailable()
	_set_session({"access_token": token, "refresh_token": str(data.get("refresh_token", "")), "expires_at": expires_at, "user": who})
	return NetReply.success(user())


func _set_session(session: Dictionary) -> void:
	var before := user()
	_session = session
	_store.save_dict(KEY, session)
	if before != user():
		user_changed.emit(user())


## {id, email} from a Supabase user record, or {} when it isn't one.
static func user_of(record: Variant) -> Dictionary:
	if not record is Dictionary:
		return {}
	var id: Variant = record.get("id", "")
	if not id is String or id.length() < 8 or id.length() > 64:
		return {}
	var email: Variant = record.get("email", "")
	return {"id": id, "email": email.left(MAX_EMAIL) if email is String else ""}


## A refusal for a 4xx answer (with the server's message), "unavailable" for
## anything else.
static func _failure(answer: Dictionary) -> NetReply:
	var status: int = answer.get("status", 0)
	if status >= 400 and status < 500:
		var reply := NetReply.refused(ServerMessage.of(status, answer.get("body")))
		reply.code = ServerMessage.code_of(answer.get("body"))
		return reply
	return NetReply.unavailable()


## Plain words for an error reply (ServerMessage); never the server's text.
static func message_of(body: Variant) -> String:
	return ServerMessage.of(400, body)
