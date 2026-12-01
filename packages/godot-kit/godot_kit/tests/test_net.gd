extends TestSuite


## Answers requests from a script instead of the network.
class FakeClient:
	extends SupabaseClient
	var answers: Array[Dictionary] = []
	var sent: Array[String] = []

	func send(_method: HTTPClient.Method, path: String, _body: Variant = null, _token := "", _extra := PackedStringArray(), _timeout := TIMEOUT) -> Dictionary:
		sent.append(path)
		return answers.pop_front() if not answers.is_empty() else {"status": 0, "body": null}


const USER_ID := "0b6b3f6e-1111-2222-3333-444455556666"


func _session_body(expires_in := 3600) -> Dictionary:
	return {"access_token": "token-a", "refresh_token": "refresh-a", "expires_in": expires_in, "user": {"id": USER_ID, "email": "keeper@example.com"}}


func test_settings_pick_only_a_complete_https_project() -> void:
	var file := ConfigFile.new()
	file.set_value("app", "environment", "production")
	file.set_value("production", "url", "https://abc.supabase.co/")
	file.set_value("production", "anon_key", "public-key")
	expect_eq(SupabaseSettings.pick(file), {"environment": "production", "url": "https://abc.supabase.co", "anon_key": "public-key"})
	file.set_value("production", "url", "http://abc.supabase.co")
	expect_eq(SupabaseSettings.pick(file), {}, "plain http is refused")
	file.set_value("app", "environment", "offline")
	expect_eq(SupabaseSettings.pick(file), {})


func test_email_and_password_checks() -> void:
	expect_true(SupabaseSession.is_email("keeper@example.com"))
	for bad in ["", "keeper", "@example.com", "keeper@", "keeper@example", "a b@example.com", "a@b@example.com", "keeper@example."]:
		expect_false(SupabaseSession.is_email(bad), bad)
	expect_eq(SupabaseSession.check("keeper@example.com", "short"), "Use a password of at least 8 characters.")
	expect_eq(SupabaseSession.check("keeper@example.com", "long enough"), "")


func test_user_records_are_checked() -> void:
	expect_eq(SupabaseSession.user_of({"id": USER_ID, "email": "k@example.com"}), {"id": USER_ID, "email": "k@example.com"})
	expect_eq(SupabaseSession.user_of({"id": 5}), {})
	expect_eq(SupabaseSession.user_of("nonsense"), {})
	expect_eq(SupabaseSession.message_of({"msg": "Invalid login credentials"}), ServerMessage.AUTH["invalid_credentials"], "known words become plain ones")
	expect_eq(SupabaseSession.message_of(null), ServerMessage.GENERIC)


func test_sign_in_keeps_the_session_and_sign_out_forgets_it() -> void:
	var client := FakeClient.new()
	var store := MemoryStore.new()
	var session := SupabaseSession.new(client, store, FixedClock.new(1_000_000))
	client.answers.append({"status": 200, "body": _session_body()})
	var reply: NetReply = await session.sign_in("keeper@example.com", "long enough")
	expect_true(reply.ok())
	expect_eq(session.user().id, USER_ID)
	var again := SupabaseSession.new(client, store, FixedClock.new(1_000_100))
	expect_eq(again.user().id, USER_ID, "the session survives a restart")
	expect_eq(await again.access_token(), "token-a")
	client.answers.append({"status": 204, "body": null})
	await again.sign_out()
	expect_false(again.signed_in())
	expect_eq(store.load_dict(SupabaseSession.KEY), {})
	client.free()


func test_a_refused_refresh_signs_out() -> void:
	var client := FakeClient.new()
	var store := MemoryStore.new()
	var session := SupabaseSession.new(client, store, FixedClock.new(1_000_000))
	client.answers.append({"status": 200, "body": _session_body(60)})
	await session.sign_in("keeper@example.com", "long enough")
	var later := SupabaseSession.new(client, store, FixedClock.new(1_000_500))
	client.answers.append({"status": 400, "body": {"msg": "Invalid Refresh Token"}})
	var reply: NetReply = await later.restore()
	expect_eq(reply.status, NetReply.REFUSED)
	expect_false(later.signed_in(), "an expired login is forgotten")
	client.free()


func test_bad_input_never_reaches_the_server() -> void:
	var client := FakeClient.new()
	var session := SupabaseSession.new(client, MemoryStore.new(), FixedClock.new(0))
	expect_eq((await session.sign_up("not an email", "long enough")).status, NetReply.REFUSED)
	expect_eq((await session.verify_code("keeper@example.com", "abc")).status, NetReply.REFUSED)
	expect_eq(client.sent.size(), 0)
	client.free()


func test_account_calls_need_a_login() -> void:
	var client := FakeClient.new()
	var session := SupabaseSession.new(client, MemoryStore.new(), FixedClock.new(1_000_000))
	expect_eq((await session.sign_out_others()).status, NetReply.REFUSED)
	expect_eq((await session.set_password("long enough")).status, NetReply.REFUSED)
	expect_eq(client.sent.size(), 0, "nothing is sent while signed out")
	client.answers.append({"status": 200, "body": _session_body()})
	await session.sign_in("keeper@example.com", "long enough")
	expect_eq((await session.set_password("short")).status, NetReply.REFUSED)
	client.answers.append({"status": 200, "body": {}})
	expect_true((await session.set_password("a new long password")).ok())
	client.answers.append({"status": 204, "body": null})
	expect_true((await session.sign_out_others()).ok())
	expect_eq(client.sent.size(), 3)
	expect_eq(client.sent[1], "/auth/v1/user")
	expect_eq(client.sent[2], "/auth/v1/logout?scope=others")
	expect_true(session.signed_in(), "this phone stays signed in")
	client.free()


func test_both_key_kinds_work() -> void:
	var legacy := SupabaseClient.new("https://abc.supabase.co", "eyJhbGciOi.legacy")
	expect_eq(legacy.bearer_for(""), "eyJhbGciOi.legacy", "a legacy anon key is a JWT and may be the bearer")
	var publishable := SupabaseClient.new("https://abc.supabase.co", "sb_publishable_abc123")
	expect_eq(publishable.bearer_for(""), "", "a publishable key is not a JWT: apikey header only")
	expect_eq(publishable.bearer_for("player-token"), "player-token", "a signed-in player's token always goes")
	legacy.free()
	publishable.free()


func test_server_text_never_reaches_the_player() -> void:
	expect_eq(ServerMessage.of(404, {"code": "PGRST202", "message": "Could not find the function public.username_available(p_name) in the schema cache"}), ServerMessage.NOT_READY)
	expect_eq(ServerMessage.of(409, {"code": "23505", "message": "duplicate key value violates unique constraint \"profiles_username_unique\""}), ServerMessage.DATABASE["23505"])
	expect_eq(ServerMessage.of(400, {"error_code": "otp_expired", "msg": "Token has expired or is invalid"}), ServerMessage.AUTH["otp_expired"])
	expect_eq(ServerMessage.of(400, {"msg": "Token has expired or is invalid"}), ServerMessage.AUTH["otp_expired"], "older replies matched by their text")
	expect_eq(ServerMessage.of(429, {"msg": "Email rate limit exceeded"}), ServerMessage.TOO_MANY)
	expect_eq(ServerMessage.of(400, {"code": "P0001", "message": "Could not make an invite code. Please try again."}), "Could not make an invite code. Please try again.", "the game's own words pass")
	expect_eq(ServerMessage.of(403, {"code": "42501", "message": "permission denied for table saves"}), ServerMessage.SIGN_IN_AGAIN, "technical words never pass")
	expect_eq(ServerMessage.of(400, {"code": "XX999", "message": "internal weirdness at line 3"}), ServerMessage.GENERIC)
	expect_eq(ServerMessage.code_of({"code": "23505"}), "23505")
