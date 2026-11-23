extends MossTestSuite


## A server in memory: one account, its cloud save and profile.
class FakeGateway:
	extends AccountGateway
	var who := {}
	var cloud: Variant = null
	var profile: Variant = null
	var uploads := 0

	func configured() -> bool:
		return true

	func user() -> Dictionary:
		return who

	func sign_up(email: String, _password: String, _name: String) -> NetReply:
		who = {"id": "user-0001", "email": email}
		user_changed.emit(who)
		return NetReply.success(who)

	func sign_in(email: String, password: String) -> NetReply:
		if password != "right password":
			return NetReply.refused("Invalid login credentials")
		who = {"id": "user-0001", "email": email}
		user_changed.emit(who)
		return NetReply.success(who)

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

	func store_profile(name: String, avatar: String) -> NetReply:
		profile = {"name": name, "avatar": avatar}
		return NetReply.success()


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
	var reply: NetReply = await account.create_account("keeper@example.com", "long enough", "  Maple  ")
	expect_true(reply.ok())
	expect_eq(account.profile_name(), "Maple")
	expect_eq(gateway.cloud.keys.progress, {"village": [1, 1, 1]})
	expect_eq(gateway.profile.name, "Maple")
	expect_true(account.last_backup() > 0)


func test_an_unchanged_save_is_not_uploaded_again() -> void:
	var gateway := FakeGateway.new()
	var account := _account(gateway, MemoryStore.new())
	await account.create_account("keeper@example.com", "long enough", "Maple")
	var before := gateway.uploads
	await account.back_up_if_changed()
	expect_eq(gateway.uploads, before)


func test_signing_in_on_a_fresh_phone_brings_the_village_back() -> void:
	var gateway := FakeGateway.new()
	gateway.cloud = {"summary": {"solved": 12, "acorns": 300}, "keys": {"progress": {"village": [1]}, "wallet": {"acorns": 300}}}
	var store := MemoryStore.new()
	_local = {"solved": 0, "acorns": 0}
	var account := _account(gateway, store)
	var restored := [false]
	account.restored.connect(func() -> void: restored[0] = true)
	var reply: NetReply = await account.sign_in("keeper@example.com", "right password")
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
	var reply: NetReply = await account.sign_in("keeper@example.com", "right password")
	expect_true(reply.ok() and reply.data.get("choice", false))
	expect_eq(account.pending.cloud, {"solved": 12, "acorns": 300})
	await account.keep_phone()
	expect_eq(gateway.cloud.keys.wallet, {"acorns": 50}, "this phone's village replaced the cloud's")
	expect_true(account.pending.is_empty())


func test_a_wrong_password_changes_nothing() -> void:
	var gateway := FakeGateway.new()
	var account := _account(gateway, MemoryStore.new())
	var reply: NetReply = await account.sign_in("keeper@example.com", "wrong")
	expect_eq(reply.status, NetReply.REFUSED)
	expect_false(account.signed_in())


func test_a_restored_save_only_writes_known_keys() -> void:
	var gateway := FakeGateway.new()
	gateway.cloud = {"summary": {"solved": 1}, "keys": {"wallet": {"acorns": 5}, "session": {"refresh_token": "planted"}, "progress": "not a dictionary"}}
	var store := MemoryStore.new()
	_local = {"solved": 0, "acorns": 0}
	var account := _account(gateway, store)
	await account.sign_in("keeper@example.com", "right password")
	expect_eq(store.load_dict("wallet"), {"acorns": 5})
	expect_eq(store.load_dict("session"), {}, "a backup can't plant a login")
	expect_eq(store.load_dict("progress"), {}, "a value of the wrong type is skipped")


func test_names_are_cleaned() -> void:
	expect_eq(Account.clean_name("  Maple\n\t "), "Maple")
	expect_eq(Account.clean_name("A very long keeper name indeed"), "A very long keeper n")
	expect_eq(Account.summary_of({"summary": {"solved": -5, "acorns": "lots"}}), {"solved": 0, "acorns": 0})


func test_offline_build_has_no_accounts() -> void:
	var account := Account.new(AccountGateway.new(), MemoryStore.new(), FixedClock.new(0), PackedStringArray(KEYS), func() -> Dictionary: return {})
	expect_false(account.configured())
	expect_eq((await account.sign_in("keeper@example.com", "right password")).status, NetReply.UNAVAILABLE)
