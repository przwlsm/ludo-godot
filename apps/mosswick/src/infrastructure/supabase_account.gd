class_name SupabaseAccount
extends AccountGateway
## Adapter: the account on Supabase. Sign-in goes through the godot-kit
## SupabaseSession; the save and profile live in the `saves` and `profiles`
## tables (supabase/migrations), which Row Level Security limits to the
## player's own row. Answers are untrusted: only the expected shapes pass.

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


func sign_up(email: String, password: String, name: String) -> NetReply:
	return await _session.sign_up(email, password, {"display_name": name.strip_edges().left(MAX_NAME)})


func sign_in(email: String, password: String) -> NetReply:
	return await _session.sign_in(email, password)


func send_code(email: String) -> NetReply:
	return await _session.send_code(email)


func verify_code(email: String, code: String) -> NetReply:
	return await _session.verify_code(email, code)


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
	var row := await _own_row("profiles", "display_name,avatar")
	if not row.ok() or row.data == null:
		return row
	var name: Variant = row.data.get("display_name", "")
	var avatar: Variant = row.data.get("avatar", "")
	return NetReply.success({"name": name if name is String else "", "avatar": avatar if avatar is String else ""})


func store_profile(name: String, avatar: String) -> NetReply:
	return await _upsert("profiles", {"display_name": name.strip_edges().left(MAX_NAME), "avatar": avatar})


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


func _failure(answer: Dictionary) -> NetReply:
	var status: int = answer.get("status", 0)
	if status == 401:
		return NetReply.refused("Please sign in again.")
	if status >= 400 and status < 500:
		return NetReply.refused(SupabaseSession.message_of(answer.get("body")))
	return NetReply.unavailable()
