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
	expect_eq(SupabaseSession.message_of({"msg": "Invalid login credentials"}), "Invalid login credentials")
	expect_eq(SupabaseSession.message_of(null), "Something went wrong. Please try again.")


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
