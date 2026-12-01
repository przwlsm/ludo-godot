class_name SupabaseAccount
extends AccountGateway
## Adapter: the account on Supabase. Sign-in goes through the godot-kit
## SupabaseSession; the save and profile live in the `saves` and `profiles`
## tables (supabase/migrations), which Row Level Security limits to the
## player's own row. A verified email is a row in `email_checks`, which only
## the server function confirm_email() writes. Answers are untrusted: only
## the expected shapes pass.

const MAX_NAME := 20

var _client: SupabaseClient
var _session: SupabaseSession


func _init(client: SupabaseClient, session: SupabaseSession) -> void:
	_client = client
	_session = session
	_session.user_changed.connect(_on_user_changed)  # a method: a lambda would leak the pair


func _on_user_changed(who: Dictionary) -> void:
	user_changed.emit(who)


func configured() -> bool:
	return true


func user() -> Dictionary:
	return _session.user()


func restore() -> NetReply:
	return await _session.restore()


## Players never see a password: the account gets a long random one, and
## they sign back in with an emailed code.
func sign_up(email: String, name: String) -> NetReply:
	var reply := await _session.sign_up(email, _hidden_password(), {"display_name": name.strip_edges().left(MAX_NAME)})
	if reply.status == NetReply.REFUSED and (reply.code in ["user_already_exists", "email_exists"] or reply.message == ServerMessage.AUTH["user_already_exists"]):
		return NetReply.refused(Account.EMAIL_TAKEN)
	return reply


func send_code(email: String) -> NetReply:
	return await _session.send_code(email)


func verify_code(email: String, code: String) -> NetReply:
	return await _session.verify_code(email, code)


func confirm_email() -> NetReply:
	var reply := await _rpc("confirm_email", {})
	if not reply.ok():
		return reply
	var verified: Variant = reply.data.get("verified", false)
	var newly: Variant = reply.data.get("newly", false)
	# The first proof also locks the account to this login, on the server in
	# the same step (supabase/migrations: security).
	return NetReply.success({"verified": verified is bool and verified, "newly": newly is bool and newly})


func email_verified() -> NetReply:
	var row := await _own_row("email_checks", "verified_at")
	if not row.ok():
		return row
	return NetReply.success({"verified": row.data != null})


func sign_out() -> NetReply:
	return await _session.sign_out()


func delete_account() -> NetReply:
	var token: String = await _session.access_token()
	if token == "":
		return NetReply.refused("Please sign in again.")
	var answer: Dictionary = await _client.send(HTTPClient.METHOD_POST, "/functions/v1/delete-account", {}, token)
	if answer.get("status", 0) != 200:
		return _failure(answer)
	await _session.sign_out()
	return NetReply.success()


func load_save() -> NetReply:
	var row := await _own_row("saves", "data,updated_at")
	if not row.ok() or row.data == null:
		return row
	var save: Variant = row.data.get("data")
	if not save is Dictionary:
		return NetReply.success(null)
	return NetReply.success({"save": save, "updated_at": str(row.data.get("updated_at", ""))})


func store_save(save: Dictionary, solved: int) -> NetReply:
	return await _upsert("saves", {"data": save, "solved": maxi(0, solved)})


func load_profile() -> NetReply:
	var row := await _own_row("profiles", "display_name,avatar")  # the title comes from this phone's village
	if not row.ok() or row.data == null:
		return row
	var name: Variant = row.data.get("display_name", "")
	var avatar: Variant = row.data.get("avatar", "")
	return NetReply.success({"name": name if name is String else "", "avatar": avatar if avatar is String else ""})


## A taken name (the unique index) or one the server's rule refuses comes
## back as the same plain refusals the app shows.
func store_profile(name: String, avatar: String, title := "") -> NetReply:
	var row := {"display_name": name.strip_edges().left(MAX_NAME), "avatar": avatar}
	if Account.TITLES.has(title):
		row["title"] = title  # only sent once earned: older servers lack the column
	var reply := await _upsert("profiles", row)
	if reply.status == NetReply.REFUSED and reply.code == "23505":
		return NetReply.refused(Account.NAME_TAKEN)
	if reply.status == NetReply.REFUSED and reply.code == "23514":
		return NetReply.refused(Account.NAME_RULE)
	return reply


## Asked before signing in too: sent with only the public key when there is
## no session.
func username_available(name: String) -> NetReply:
	var token: String = await _session.access_token()
	var answer: Dictionary = await _client.send(HTTPClient.METHOD_POST, "/rest/v1/rpc/username_available", {"p_name": name.left(MAX_NAME)}, token)
	if answer.get("status", 0) == 404:
		return NetReply.refused(Account.SERVER_NOT_READY)  # the usernames migration isn't on the server yet
	if answer.get("status", 0) != 200:
		return _failure(answer)
	var body: Variant = answer.get("body")
	var available: Variant = body.get("available") if body is Dictionary else null
	return NetReply.success({"available": available is bool and available})


func my_invite() -> NetReply:
	return await _rpc("my_invite", {})


func redeem_invite(code: String) -> NetReply:
	return await _rpc("redeem_invite", {"p_code": code.left(32)})


func collect_gifts() -> NetReply:
	return await _rpc("collect_gifts", {})


func add_friend(code: String) -> NetReply:
	return await _rpc("add_friend", {"p_code": code.left(32)})


func post_daily_time(day: int, seconds: int) -> NetReply:
	return await _rpc("post_daily_time", {"p_day": day, "p_seconds": seconds})


func friends_daily(day: int) -> NetReply:
	return await _rpc("friends_daily", {"p_day": day})


func friends_week(day: int) -> NetReply:
	return await _rpc("friends_week", {"p_day": day})


## Calls a database function (supabase/migrations: invites). data is the
## answer when it is an object, else {}.
func _rpc(function_name: String, args: Dictionary) -> NetReply:
	var token: String = await _session.access_token()
	if token == "":
		return NetReply.refused("Please sign in again.")
	var answer: Dictionary = await _client.send(HTTPClient.METHOD_POST, "/rest/v1/rpc/" + function_name, args, token)
	if answer.get("status", 0) != 200:
		return _failure(answer)
	var body: Variant = answer.get("body")
	return NetReply.success(body if body is Dictionary else {})


## The signed-in player's row of a table (data null when there is none).
func _own_row(table: String, columns: String) -> NetReply:
	var id: String = user().get("id", "")
	var token: String = await _session.access_token()
	if id == "" or token == "":
		return NetReply.refused("Please sign in again.")
	var answer: Dictionary = await _client.send(HTTPClient.METHOD_GET, "/rest/v1/%s?select=%s&user_id=eq.%s" % [table, columns, id.uri_encode()], null, token)
	if answer.get("status", 0) != 200:
		return _failure(answer)
	var rows: Variant = answer.get("body")
	if not rows is Array or rows.is_empty() or not rows[0] is Dictionary:
		return NetReply.success(null)
	return NetReply.success(rows[0])


func _upsert(table: String, values: Dictionary) -> NetReply:
	var id: String = user().get("id", "")
	var token: String = await _session.access_token()
	if id == "" or token == "":
		return NetReply.refused("Please sign in again.")
	var row := values.duplicate()
	row["user_id"] = id
	var answer: Dictionary = await _client.send(HTTPClient.METHOD_POST, "/rest/v1/%s?on_conflict=user_id" % table, row, token, PackedStringArray(["Prefer: resolution=merge-duplicates,return=minimal"]))
	var status: int = answer.get("status", 0)
	return NetReply.success() if status >= 200 and status < 300 else _failure(answer)


static func _hidden_password() -> String:
	return Crypto.new().generate_random_bytes(32).hex_encode()


func _failure(answer: Dictionary) -> NetReply:
	var status: int = answer.get("status", 0)
	if status == 401:
		return NetReply.refused("Please sign in again.")
	if status >= 400 and status < 500:
		# Plain words only (ServerMessage); the code tells refusals apart.
		var reply := NetReply.refused(ServerMessage.of(status, answer.get("body")))
		reply.code = ServerMessage.code_of(answer.get("body"))
		return reply
	return NetReply.unavailable()
