extends MossTestSuite


## A server in memory: one account, its cloud save and profile. The code
## emailed is always CODE; only a login made with it can verify the email.
class FakeGateway:
	extends AccountGateway
	const CODE := "123456"
	var who := {}
	var taken := false
	var verified := false
	var by_code := false
	var cloud: Variant = null
	var profile: Variant = null
	var uploads := 0
	var locked := 0
	## Usernames other players hold (lower case).
	var names := {}

	func configured() -> bool:
		return true

	func user() -> Dictionary:
		return who

	func sign_up(email: String, _name: String) -> NetReply:
		if taken:
			return NetReply.refused(Account.EMAIL_TAKEN)
		who = {"id": "user-0001", "email": email}
		by_code = false
		user_changed.emit(who)
		return NetReply.success(who)

	func send_code(_email: String) -> NetReply:
		return NetReply.success()

	func verify_code(email: String, code: String) -> NetReply:
		if code != CODE:
			return NetReply.refused("Token has expired or is invalid")
		who = {"id": "user-0001", "email": email}
		by_code = true
		user_changed.emit(who)
		return NetReply.success(who)

	func confirm_email() -> NetReply:
		var newly := by_code and not verified
		verified = verified or by_code
		locked += 1 if newly else 0
		return NetReply.success({"verified": verified, "newly": newly})

	func email_verified() -> NetReply:
		return NetReply.success({"verified": verified})

	func sign_out() -> NetReply:
		who = {}
		user_changed.emit(who)
		return NetReply.success()

	func load_save() -> NetReply:
		return NetReply.success({"save": cloud, "updated_at": ""} if cloud is Dictionary else null)

	func store_save(save: Dictionary, _solved: int) -> NetReply:
		cloud = save
		uploads += 1
		return NetReply.success()

	func load_profile() -> NetReply:
		return NetReply.success(profile)

	func store_profile(name: String, avatar: String, _title := "") -> NetReply:
		if names.has(name.to_lower()):
			return NetReply.refused(Account.NAME_TAKEN)
		profile = {"name": name, "avatar": avatar}
		return NetReply.success()

	func username_available(name: String) -> NetReply:
		return NetReply.success({"available": not names.has(name.to_lower())})


const KEYS := ["progress", "wallet", "profile"]

var _local := {"solved": 0, "acorns": 0}


func _account(gateway: FakeGateway, store: MemoryStore) -> Account:
	return Account.new(gateway, store, FixedClock.new(1_000_000), PackedStringArray(KEYS), func() -> Dictionary: return _local)


func test_a_new_account_backs_this_phone_up() -> void:
	var gateway := FakeGateway.new()
	var store := MemoryStore.new()
	store.save_dict("progress", {"village": [1, 1, 1]})
	_local = {"solved": 3, "acorns": 40}
	var account := _account(gateway, store)
	var reply: NetReply = await account.create_account("keeper@example.com", "  Maple  ")
	expect_true(reply.ok())
	expect_eq(account.profile_name(), "Maple")
	expect_eq(gateway.cloud.keys.progress, {"village": [1, 1, 1]})
	expect_eq(gateway.profile.name, "Maple")
	expect_true(account.last_backup() > 0)
	expect_false(account.email_verified(), "verifying the email comes later")


func test_an_unchanged_save_is_not_uploaded_again() -> void:
	var gateway := FakeGateway.new()
	var account := _account(gateway, MemoryStore.new())
	await account.create_account("keeper@example.com", "Maple")
	var before := gateway.uploads
	await account.back_up_if_changed()
	expect_eq(gateway.uploads, before)


func test_a_quiet_backup_never_replaces_more_progress_with_less() -> void:
	var gateway := FakeGateway.new()
	var store := MemoryStore.new()
	_local = {"solved": 12, "acorns": 40}
	var account := _account(gateway, store)
	await account.create_account("keeper@example.com", "Maple")
	var before := gateway.uploads
	# The save on this phone was damaged or reset: the cloud keeps 12 solves.
	store.save_dict("progress", {})
	_local = {"solved": 0, "acorns": 0}
	await account.back_up_if_changed()
	expect_eq(gateway.uploads, before, "a quiet backup keeps the bigger cloud save")
	expect_eq(int(gateway.cloud.summary.solved), 12)
	var reply: NetReply = await account.back_up(true)
	expect_true(reply.ok(), "Back up now still can")
	_local = {"solved": 3, "acorns": 0}
	store.save_dict("progress", {"village": [1]})
	await account.back_up_if_changed()
	expect_eq(int(gateway.cloud.summary.solved), 3, "after that, play backs up again")


func test_signing_in_on_a_fresh_phone_brings_the_village_back() -> void:
	var gateway := FakeGateway.new()
	gateway.cloud = {"summary": {"solved": 12, "acorns": 300}, "keys": {"progress": {"village": [1]}, "wallet": {"acorns": 300}}}
	var store := MemoryStore.new()
	_local = {"solved": 0, "acorns": 0}
	var account := _account(gateway, store)
	var restored := [false]
	account.restored.connect(func() -> void: restored[0] = true)
	var reply: NetReply = await account.verify_code("keeper@example.com", FakeGateway.CODE)
	expect_true(reply.ok())
	expect_true(restored[0], "the game reloads from the cloud save")
	expect_eq(store.load_dict("wallet"), {"acorns": 300})


func test_progress_on_both_sides_asks_which_to_keep() -> void:
	var gateway := FakeGateway.new()
	gateway.cloud = {"summary": {"solved": 12, "acorns": 300}, "keys": {"wallet": {"acorns": 300}}}
	var store := MemoryStore.new()
	store.save_dict("wallet", {"acorns": 50})
	_local = {"solved": 4, "acorns": 50}
	var account := _account(gateway, store)
	var reply: NetReply = await account.verify_code("keeper@example.com", FakeGateway.CODE)
	expect_true(reply.ok() and reply.data.get("choice", false))
	expect_eq(account.pending.cloud, {"solved": 12, "acorns": 300})
	await account.keep_phone()
	expect_eq(gateway.cloud.keys.wallet, {"acorns": 50}, "this phone's village replaced the cloud's")
	expect_true(account.pending.is_empty())


func test_a_wrong_code_changes_nothing() -> void:
	var gateway := FakeGateway.new()
	var account := _account(gateway, MemoryStore.new())
	var reply: NetReply = await account.verify_code("keeper@example.com", "000000")
	expect_eq(reply.status, NetReply.REFUSED)
	expect_false(account.signed_in())
	expect_false(gateway.verified)


func test_signing_in_with_a_code_verifies_the_email() -> void:
	var gateway := FakeGateway.new()
	var account := _account(gateway, MemoryStore.new())
	var reply: NetReply = await account.verify_code("keeper@example.com", FakeGateway.CODE)
	expect_true(reply.ok())
	expect_true(account.email_verified())
	expect_eq(gateway.locked, 1, "the first proof locks the account to its owner")


func test_verifying_later_from_the_profile() -> void:
	var gateway := FakeGateway.new()
	var store := MemoryStore.new()
	_local = {"solved": 4, "acorns": 50}
	var account := _account(gateway, store)
	await account.create_account("keeper@example.com", "Maple")
	expect_false((await account.verify_email("999999")).ok(), "a wrong code verifies nothing")
	expect_false(account.email_verified())
	var reply: NetReply = await account.verify_email(FakeGateway.CODE)
	expect_true(reply.ok())
	expect_true(account.email_verified())
	expect_true(account.pending.is_empty(), "verifying never asks which village to keep")
	var again := _account(gateway, store)
	await again.start()
	expect_true(again.email_verified(), "the status is read back on the next start")
	await again.sign_out()
	expect_false(again.email_verified())


func test_a_taken_email_is_refused() -> void:
	var gateway := FakeGateway.new()
	gateway.taken = true
	var account := _account(gateway, MemoryStore.new())
	var reply: NetReply = await account.create_account("keeper@example.com", "Maple")
	expect_eq(reply.message, Account.EMAIL_TAKEN)
	expect_false(account.signed_in())
	expect_eq(gateway.uploads, 0)


func test_only_a_signed_in_player_can_verify() -> void:
	var account := _account(FakeGateway.new(), MemoryStore.new())
	expect_eq((await account.verify_email(FakeGateway.CODE)).status, NetReply.REFUSED)


func test_a_restored_save_only_writes_known_keys() -> void:
	var gateway := FakeGateway.new()
	gateway.cloud = {"summary": {"solved": 1}, "keys": {"wallet": {"acorns": 5}, "session": {"refresh_token": "planted"}, "progress": "not a dictionary"}}
	var store := MemoryStore.new()
	_local = {"solved": 0, "acorns": 0}
	var account := _account(gateway, store)
	await account.verify_code("keeper@example.com", FakeGateway.CODE)
	expect_eq(store.load_dict("wallet"), {"acorns": 5})
	expect_eq(store.load_dict("session"), {}, "a backup can't plant a login")
	expect_eq(store.load_dict("progress"), {}, "a value of the wrong type is skipped")


func test_names_are_cleaned() -> void:
	expect_eq(Account.clean_name("  Maple\n\t "), "Maple")
	expect_eq(Account.clean_name("A very long keeper name indeed"), "A very long keeper n")
	expect_eq(Account.clean_name("Ma\u202Eple\u200B"), "Maple", "direction and zero-width marks are dropped")
	expect_eq(Account.summary_of({"summary": {"solved": -5, "acorns": "lots"}}), {"solved": 0, "acorns": 0})


func test_offline_build_has_no_accounts() -> void:
	var account := Account.new(AccountGateway.new(), MemoryStore.new(), FixedClock.new(0), PackedStringArray(KEYS), func() -> Dictionary: return {})
	expect_false(account.configured())
	expect_eq((await account.verify_code("keeper@example.com", FakeGateway.CODE)).status, NetReply.UNAVAILABLE)


func test_usernames_follow_one_rule() -> void:
	for good: String in ["Maple", "moss_keeper", "Fern42", "abc", "A23456789_123456789B".left(20)]:
		expect_eq(Account.username_problem(good), "", "%s is fine" % good)
	for bad: String in ["", "ab", "Moss Keeper", "maple!", "émile", "a".repeat(21), "dot.name"]:
		expect_eq(Account.username_problem(bad), Account.NAME_RULE, "%s is refused" % bad)


func test_a_taken_username_makes_no_account() -> void:
	var gateway := FakeGateway.new()
	gateway.names["maple"] = true
	var account := _account(gateway, MemoryStore.new())
	var reply: NetReply = await account.create_account("keeper@example.com", "MAPLE")
	expect_eq(reply.message, Account.NAME_TAKEN, "names are unique ignoring case")
	expect_false(account.signed_in(), "the name is checked before the account is made")
	var bad: NetReply = await account.create_account("keeper@example.com", "Moss Keeper")
	expect_eq(bad.message, Account.NAME_RULE)
	var fine: NetReply = await account.create_account("keeper@example.com", "Fern", "woods")
	expect_true(fine.ok())
	expect_eq(gateway.profile, {"name": "Fern", "avatar": "woods"}, "the chosen avatar goes up with the name")


func test_a_taken_name_never_replaces_the_one_you_have() -> void:
	var gateway := FakeGateway.new()
	var account := _account(gateway, MemoryStore.new())
	await account.create_account("keeper@example.com", "Fern")
	gateway.names["maple"] = true
	var reply: NetReply = await account.set_profile("Maple", "woods")
	expect_eq(reply.message, Account.NAME_TAKEN)
	expect_eq(account.profile_name(), "Fern", "the phone keeps the name the server accepted")


func test_checking_a_name_needs_the_server() -> void:
	var account := _account(FakeGateway.new(), MemoryStore.new())
	var free: NetReply = await account.check_username("Fern")
	expect_true(free.ok() and free.data.available)
	var offline := Account.new(AccountGateway.new(), MemoryStore.new(), FixedClock.new(0), PackedStringArray(KEYS), func() -> Dictionary: return _local)
	var reply: NetReply = await offline.check_username("Fern")
	expect_false(reply.ok(), "no server, no answer")
