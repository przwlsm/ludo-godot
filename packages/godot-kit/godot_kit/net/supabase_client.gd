class_name SupabaseClient
extends Node
## Sends JSON requests to one Supabase project and waits for the answer. A
## Node because Godot's HTTPRequest is; the composition root adds it to the
## tree. Every request carries the project's key (the legacy anon key or the
## newer publishable key: either works), plus the player's access token when
## there is one. Tests override `send`.

const TIMEOUT := 15.0
## Answers bigger than this are dropped (a save is a few KB).
const MAX_BODY_BYTES := 1024 * 1024

var url: String
var anon_key: String


func _init(p_url := "", p_anon_key := "") -> void:
	url = p_url
	anon_key = p_anon_key
	name = "SupabaseClient"


## What goes in "Authorization: Bearer": the player's token when signed in;
## otherwise a legacy anon key (a JWT, "eyJ..."). A new publishable key
## ("sb_publishable_...") is not a JWT, so it rides only in "apikey".
func bearer_for(token: String) -> String:
	if token != "":
		return token
	return anon_key if anon_key.begins_with("eyJ") else ""


## Returns {status, body}: the HTTP status (0 when the server could not be
## reached) and the parsed JSON body (null when empty, too big or not JSON).
func send(method: HTTPClient.Method, path: String, body: Variant = null, token := "", extra_headers := PackedStringArray(), timeout := TIMEOUT) -> Dictionary:
	if not is_inside_tree() or url == "":
		return {"status": 0, "body": null}
	var request := HTTPRequest.new()
	request.timeout = timeout
	request.body_size_limit = MAX_BODY_BYTES
	add_child(request)
	var headers := PackedStringArray(["apikey: " + anon_key, "Content-Type: application/json"])
	var bearer := bearer_for(token)
	if bearer != "":
		headers.append("Authorization: Bearer " + bearer)
	headers.append_array(extra_headers)
	var payload := "" if body == null else JSON.stringify(body)
	if request.request(url + path, headers, method, payload) != OK:
		request.queue_free()
		return {"status": 0, "body": null}
	var result: Array = await request.request_completed
	request.queue_free()
	if result[0] != HTTPRequest.RESULT_SUCCESS:
		return {"status": 0, "body": null}
	var text := (result[3] as PackedByteArray).get_string_from_utf8()
	return {"status": result[1], "body": JSON.parse_string(text) if text.strip_edges() != "" else null}
