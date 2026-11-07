class_name SupabaseAuth
extends AuthGateway
## Adapter: Supabase Auth over HTTP, making the same calls as the reference
## app's client (signInAnonymously, updateUser, signInWithPassword, ...). The
## session (tokens and user) is saved through the KeyValueStore, so the player
## stays signed in, and the access token is refreshed shortly before it expires.

const KEY := "session"
## Refresh when the token has less than this many seconds left.
const REFRESH_MARGIN := 60

var _http: SupabaseHttp
var _store: KeyValueStore
var _clock: Clock
## {access_token, refresh_token, expires_at, user: {id, email, guest}}.
var _session := {}


func _init(http: SupabaseHttp, store: KeyValueStore, clock: Clock) -> void:
	_http = http
	_store = store
	_clock = clock
	var saved := store.load_dict(KEY)
	if saved.get("refresh_token", "") is String and saved.get("refresh_token", "") != "":
		_session = saved


func configured() -> bool:
	return true


func user() -> Dictionary:
	return _session.get("user", {})


func restore() -> ServerReply:
	if _session.is_empty():
		return ServerReply.success(null, {})
	if _expiring():
		return await _refresh()
	return ServerReply.success(null, user())


func sign_in_guest() -> ServerReply:
	return await _session_call(HTTPClient.METHOD_POST, "/auth/v1/signup", {"data": {}})


func sign_up(email: String, password: String, username: String) -> ServerReply:
	var meta := {"username": username.strip_edges()} if username.strip_edges() != "" else {}
	if user().get("guest", false):
		# Upgrade in place: the same user id keeps the guest's progress. The
		# guest flag lives in the token, so a fresh one is needed afterwards.
		var token := await access_token()
		var answer := await _http.send(HTTPClient.METHOD_PUT, "/auth/v1/user", {"email": email.strip_edges(), "password": password, "data": meta}, token)
		if answer.status != 200:
			return _failure(answer)
		return await _refresh()
	var reply := await _session_call(HTTPClient.METHOD_POST, "/auth/v1/signup", {"email": email.strip_edges(), "password": password, "data": meta})
	if reply.ok() and user().is_empty():
		return ServerReply.refused("Check your email to confirm your account, then sign in.")
	return reply


func sign_in(email: String, password: String) -> ServerReply:
	return await _session_call(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=password", {"email": email.strip_edges(), "password": password})


func send_sign_in_link(email: String) -> ServerReply:
	# Existing accounts only: new players start as a guest and add an email.
	var answer := await _http.send(HTTPClient.METHOD_POST, "/auth/v1/otp", {"email": email.strip_edges(), "create_user": false})
	return ServerReply.success() if answer.status == 200 else _failure(answer)


func sign_out() -> ServerReply:
	var token: String = _session.get("access_token", "")
	if token != "":
		await _http.send(HTTPClient.METHOD_POST, "/auth/v1/logout", null, token)
	_set_session({})
	return ServerReply.success()


func access_token() -> String:
	if _session.is_empty():
		return ""
	if _expiring():
		await _refresh()
	return _session.get("access_token", "")


func _expiring() -> bool:
	return int(_session.get("expires_at", 0)) - _clock.now_unix() < REFRESH_MARGIN


func _refresh() -> ServerReply:
	var refresh_token: String = _session.get("refresh_token", "")
	if refresh_token == "":
		return ServerReply.refused("Please sign in again.")
	var reply := await _session_call(HTTPClient.METHOD_POST, "/auth/v1/token?grant_type=refresh_token", {"refresh_token": refresh_token})
	if reply.status == ServerReply.REFUSED:
		# The server no longer accepts this login: forget it.
		_set_session({})
	return reply


## A call that answers with a session; adopts it.
func _session_call(method: HTTPClient.Method, path: String, body: Dictionary) -> ServerReply:
	var answer := await _http.send(method, path, body)
	if answer.status != 200 or not answer.body is Dictionary:
		return _failure(answer)
	var data: Dictionary = answer.body
	if data.get("access_token", "") == "":
		# Registered, but no session until the email is confirmed.
		return ServerReply.success(null, {})
	var expires_at := int(data.get("expires_at", _clock.now_unix() + int(data.get("expires_in", 3600))))
	_set_session({
		"access_token": data.access_token,
		"refresh_token": data.get("refresh_token", ""),
		"expires_at": expires_at,
		"user": user_of(data.get("user", {})),
	})
	return ServerReply.success(null, user())


func _set_session(session: Dictionary) -> void:
	var before := user()
	_session = session
	_store.save_dict(KEY, session)
	if before != user():
		user_changed.emit(user())


## {id, email, guest} from a Supabase user record.
static func user_of(record: Variant) -> Dictionary:
	if not record is Dictionary or str(record.get("id", "")) == "":
		return {}
	var email: Variant = record.get("email", "")
	return {"id": str(record.id), "email": email if email is String else "", "guest": record.get("is_anonymous", false) == true}


## A refusal for a 4xx answer (with the server's message), "unavailable" for
## anything else.
static func _failure(answer: Dictionary) -> ServerReply:
	var status: int = answer.get("status", 0)
	if status >= 400 and status < 500:
		return ServerReply.refused(message_of(answer.get("body")))
	return ServerReply.unavailable()


static func message_of(body: Variant) -> String:
	if body is Dictionary:
		for key in ["msg", "error_description", "message", "error"]:
			if body.get(key, "") is String and body.get(key, "") != "":
				return body[key]
	return "Something went wrong. Please try again."
