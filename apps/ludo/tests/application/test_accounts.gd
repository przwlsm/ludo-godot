extends LudoTestSuite
## Accounts and the server wallet, without a network: config, mapping server
## answers onto the Profile, error handling, sign-up rules, and AccountService
## driven by fake gateways.

const OCT_25 := 1792929600
const DAY := 20751
const UID := "6f1c2a9e-3b7d-4c55-8e21-0a9b8c7d6e5f"


class FakeAuth:
	extends AuthGateway
	var who := {}

	func configured() -> bool:
		return true

	func user() -> Dictionary:
		return who

	func sign_in_guest() -> ServerReply:
		who = {"id": UID, "email": "", "guest": true}
		user_changed.emit(who)
		return ServerReply.success(null, who)

	func sign_in(_email: String, _password: String) -> ServerReply:
		who = {"id": UID, "email": "a@b.co", "guest": false}
		user_changed.emit(who)
		return ServerReply.success(null, who)


class FakeWallet:
	extends WalletGateway

	func get_wallet(profile: Profile) -> ServerReply:
		return ServerReply.success(WalletMapper.apply_wallet(profile, {"coins": 4321, "gems": 7, "xp": 150}, UID))

	func get_rewards(profile: Profile) -> ServerReply:
		return ServerReply.success(WalletMapper.apply_rewards(profile, {"spinsToday": 2}, UID, DAY))


func _profiles() -> ProfileService:
	return ProfileService.new(MemoryStore.new(), FixedClock.new(OCT_25), SequenceRandom.new([3] as Array[int]))


# ---------- config ----------

func test_the_config_picks_the_named_environment() -> void:
	var file := ConfigFile.new()
	expect_eq(ServerConfig.pick(file), {}, "no [app] section: offline")
	file.set_value("app", "environment", "sandbox")
	file.set_value("sandbox", "url", "")
	expect_eq(ServerConfig.pick(file), {}, "an empty url: offline")
	file.set_value("sandbox", "url", "http://insecure.example")
	file.set_value("sandbox", "anon_key", "k")
	expect_eq(ServerConfig.pick(file), {}, "https only")
	file.set_value("sandbox", "url", "https://abcd.supabase.co/")
	expect_eq(ServerConfig.pick(file), {"environment": "sandbox", "url": "https://abcd.supabase.co", "anon_key": "k"})
	file.set_value("app", "environment", "offline")
	expect_eq(ServerConfig.pick(file), {})


func test_server_dates_become_day_numbers() -> void:
	expect_eq(UtcDay.day_of("2026-10-25"), DAY)
	expect_eq(UtcDay.day_of("2026-12-01T10:00:00+00:00"), UtcDay.day_of("2026-12-01"))
	expect_eq(UtcDay.day_of("2000-02-29"), 11016)
	expect_eq(UtcDay.day_of("not a date"), -1)
	for day in [0, 11016, DAY, 30000]:
		expect_eq(UtcDay.day_of(UtcDay.date_string(day)), day)


# ---------- server answers ----------

func test_a_wallet_answer_maps_onto_the_profile() -> void:
	var p := Profile.new()
	p.name = "Arjun"
	p.owned.append("emerald-crown")
	var wallet := {
		"coins": 2500, "gems": 33, "xp": 400, "games": 12, "wins": 7, "streak": 2, "bestStreak": 5,
		"piggyCoins": 400, "lastGift": "2026-10-24", "giftStreak": 3, "lastRescue": null,
		"lastSpin": "2026-10-25", "spinStreak": 4, "clubUntil": "2026-11-20T08:00:00+00:00",
		"owned": ["ruby", "not-in-this-app"],
	}
	var next := WalletMapper.apply_wallet(p, wallet, UID)
	expect_eq([next.uid, next.coins, next.gems, next.xp], [UID, 2500, 33, 400])
	expect_eq([next.games, next.wins, next.win_streak, next.best_streak, next.piggy_coins], [12, 7, 2, 5, 400])
	expect_eq([next.gift_day, next.gift_streak, next.rescue_day, next.spin_day, next.spin_streak], [DAY - 1, 3, -1, DAY, 4])
	expect_true(next.is_club(DAY))
	expect_true(next.owns("ruby"))
	expect_false(next.owns("not-in-this-app"), "unknown ids are skipped")
	expect_true(next.owns("emerald-crown"), "items only this app sells are kept")
	expect_eq(next.name, "Arjun", "the server doesn't own the name here")
	expect_eq(p.coins, Profile.START_COINS, "the input is not changed")


func test_a_rewards_answer_maps_missions_spins_ads_and_the_pass() -> void:
	var rewards := {
		"missions": [{"id": "play-3", "progress": 2, "claimed": false}, {"id": "spin-1", "progress": 1, "claimed": true}],
		"spinsToday": 2, "ads": {"coin": 1, "spin": 2},
		"season": {"number": 10, "xp": 620, "premium": true, "freeClaimed": [1, 2], "premiumClaimed": [1]},
		"wallet": {"coins": 10},
	}
	var next := WalletMapper.apply_rewards(Profile.new(), rewards, UID, DAY)
	expect_eq(Missions.progress(next, DAY, "play-3"), 2)
	expect_true(Missions.claimed(next, DAY, "spin-1"))
	expect_eq(LuckySpin.spins_used(next, DAY), 2)
	expect_eq(AdRewards.used(next, DAY, AdRewards.SPIN), 2)
	expect_eq([next.season, next.pass_xp, next.royal], [10, 620, true])
	expect_eq(next.claimed_free, [1, 2] as Array[int])
	expect_eq(next.coins, 10)


func test_server_errors_are_refusals_or_unavailable() -> void:
	var ok: Variant = SupabaseWallet.classify({"status": 200, "body": {"coins": 1}})
	expect_eq(ok, {"coins": 1})
	var refused: ServerReply = SupabaseWallet.classify({"status": 400, "body": {"code": "P0001", "message": "Today's gift is claimed. Come back tomorrow!"}})
	expect_eq([refused.status, refused.message], [ServerReply.REFUSED, "Today's gift is claimed. Come back tomorrow!"])
	var rest: ServerReply = SupabaseWallet.classify({"status": 404, "body": {"code": "PGRST202", "message": "not found"}})
	expect_eq(rest.status, ServerReply.UNAVAILABLE, "a PostgREST error is not a game rule")
	expect_eq((SupabaseWallet.classify({"status": 0, "body": null}) as ServerReply).status, ServerReply.UNAVAILABLE)


func test_auth_records_and_messages() -> void:
	expect_eq(SupabaseAuth.user_of({"id": UID, "email": null, "is_anonymous": true}), {"id": UID, "email": "", "guest": true})
	expect_eq(SupabaseAuth.user_of({}), {})
	expect_eq(SupabaseAuth.message_of({"error": "invalid_grant", "error_description": "Invalid login credentials"}), "Invalid login credentials")
	expect_eq(SupabaseAuth.message_of({"code": 422, "msg": "User already registered"}), "User already registered")


# ---------- accounts ----------

func test_sign_up_rules_follow_the_spec() -> void:
	expect_eq(AccountRules.username_problem("rumble_king7"), "")
	expect_true(AccountRules.username_problem("Rumble") != "", "lowercase only")
	expect_true(AccountRules.username_problem("a_very_long_username") != "", "16 at most")
	expect_true(AccountRules.password_problem("1234567") != "")
	expect_eq(AccountRules.password_problem("12345678"), "")
	expect_eq(AccountRules.display_name_problem("Arjun Rao"), "")
	expect_true(AccountRules.display_name_problem("x".repeat(21)) != "")
	expect_eq(AccountRules.email_problem("player@example.com"), "")
	expect_true(AccountRules.email_problem("player@") != "")


func test_a_guest_session_turns_on_the_guest_rules() -> void:
	var profiles := _profiles()
	var account := AccountService.new(FakeAuth.new(), FakeWallet.new(), profiles)
	expect_true(profiles.is_member(), "nobody signed in: the phone's own wallet")
	await account.continue_as_guest()
	expect_true(account.is_guest())
	expect_false(profiles.is_member(), "a guest earns into the vault")
	expect_false(profiles.gift_available(), "guests can't claim gifts")


func test_a_member_syncs_the_server_wallet() -> void:
	var profiles := _profiles()
	var account := AccountService.new(FakeAuth.new(), FakeWallet.new(), profiles)
	var refused: ServerReply = await account.sync()
	expect_eq(refused.status, ServerReply.REFUSED, "only members have a server wallet")
	await account.sign_in("a@b.co", "secret123")
	expect_true(account.is_member())
	var reply: ServerReply = await account.sync()
	expect_true(reply.ok())
	expect_eq([profiles.profile.coins, profiles.profile.gems, profiles.profile.uid], [4321, 7, UID])
	expect_eq(LuckySpin.spins_used(profiles.profile, profiles.day()), 2)


func test_sign_up_checks_the_rules_before_the_server() -> void:
	var account := AccountService.new(FakeAuth.new(), FakeWallet.new(), _profiles())
	var reply: ServerReply = await account.sign_up("player@example.com", "short", "rumble")
	expect_eq([reply.status, reply.message], [ServerReply.REFUSED, AccountRules.password_problem("short")])
