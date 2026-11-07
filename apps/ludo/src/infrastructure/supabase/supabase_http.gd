class_name SupabaseHttp
extends Node
## Sends JSON requests to one Supabase project and waits for the answer. It is
## a Node because Godot's HTTPRequest is; the composition root adds it to the
## tree. Every request carries the project's anon key, plus the player's access
## token when there is one.

const TIMEOUT := 15.0

var url: String
var anon_key: String


func _init(p_url: String, p_anon_key: String) -> void:
	url = p_url
	anon_key = p_anon_key
	name = "SupabaseHttp"


## Returns {status, body}: the HTTP status (0 when the server could not be
## reached) and the parsed JSON body (null when empty or not JSON).
func send(method: HTTPClient.Method, path: String, body: Variant = null, token := "", timeout := TIMEOUT) -> Dictionary:
	if not is_inside_tree():
		return {"status": 0, "body": null}
	var request := HTTPRequest.new()
	request.timeout = timeout
	add_child(request)
	var headers := PackedStringArray([
		"apikey: " + anon_key,
		"Authorization: Bearer " + (token if token != "" else anon_key),
		"Content-Type: application/json",
	])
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
