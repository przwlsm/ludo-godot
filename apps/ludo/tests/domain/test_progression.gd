extends LudoTestSuite


func _with_xp(xp: int) -> Profile:
	var p := Profile.new()
	p.pass_xp = xp
	return p


func test_tiers_fill_every_150_xp_and_stop_at_30() -> void:
	expect_eq(RoyalPass.tier_reached(0), 0)
	expect_eq(RoyalPass.tier_reached(149), 0)
	expect_eq(RoyalPass.tier_reached(150), 1)
	expect_eq(RoyalPass.tier_reached(RoyalPass.MAX_XP + 999), 30)
	expect_eq(RoyalPass.xp_into_tier(170), 20)
	expect_eq(RoyalPass.xp_into_tier(RoyalPass.MAX_XP), RoyalPass.TIER_XP)


func test_pass_tiers_pay_the_spec_rewards() -> void:
	expect_eq(RoyalPass.tier_reward(1, false), {"coins": 90, "gems": 0})
	expect_eq(RoyalPass.tier_reward(5, false), {"coins": 130, "gems": 15})
	expect_eq(RoyalPass.tier_reward(1, true), {"coins": 165, "gems": 0})
	expect_eq(RoyalPass.tier_reward(25, true), {"coins": 525, "gems": 10})
	expect_eq(RoyalPass.tier_reward(30, true), {"coins": 600, "gems": 50})
	expect_eq(RoyalPass.ROYAL_GEMS, 250)


func test_a_tier_is_claimed_once_and_only_when_reached() -> void:
	var p := _with_xp(5 * RoyalPass.TIER_XP)
	expect_null(Progression.claim_tier(p, 6, false), "tier 6 not reached")
	var claimed := Progression.claim_tier(p, 5, false)
	expect_eq(claimed.coins, p.coins + 130)
	expect_eq(claimed.gems, p.gems + 15)
	expect_null(Progression.claim_tier(claimed, 5, false), "already claimed")


func test_the_royal_track_needs_the_royal_pass() -> void:
	var p := _with_xp(RoyalPass.TIER_XP)
	expect_null(Progression.claim_tier(p, 1, true))
	p.gems = RoyalPass.ROYAL_GEMS
	var royal := Progression.unlock_royal(p)
	expect_eq(royal.gems, 0)
	var claimed := Progression.claim_tier(royal, 1, true)
	expect_eq(claimed.coins, royal.coins + 165)


func test_unlocking_royal_needs_enough_gems() -> void:
	var p := Profile.new()
	p.gems = RoyalPass.ROYAL_GEMS - 1
	expect_null(Progression.unlock_royal(p))


func test_a_new_season_resets_the_pass_but_keeps_items() -> void:
	var p := _with_xp(900)
	p.season = 3
	p.royal = true
	p.claimed_free.append(1)
	p.owned.append("ruby")
	var next := Progression.start_season(p, 4)
	expect_eq(next.pass_xp, 0)
	expect_false(next.royal)
	expect_true(next.claimed_free.is_empty())
	expect_true(next.owns("ruby"))
	expect_eq(Progression.start_season(next, 4), next, "same season is unchanged")


func test_only_owned_items_can_be_equipped() -> void:
	var p := Profile.new()
	expect_null(Progression.equip(p, "royal"))
	p.owned.append("royal")
	expect_eq(Progression.equip(p, "royal").board, "royal")


func test_a_damaged_save_loads_as_safe_values() -> void:
	var p := Profile.from_dict({"coins": "lots", "gems": -5, "owned": ["royal", "made-up", 3], "board": "royal", "dice": "royal", "claimed_free": [1, 1, 99, "x"]})
	expect_eq(p.coins, Profile.START_COINS)
	expect_eq(p.gems, 0)
	expect_true(p.owns("royal"))
	expect_false(p.owns("made-up"))
	expect_eq(p.board, "royal")
	expect_eq(p.dice, Cosmetics.DEFAULT_DICE, "a board id is not a dice")
	expect_eq(p.claimed_free, [1] as Array[int])


func test_a_profile_survives_a_save_round_trip() -> void:
	var p := Missions.record(LuckySpin.spin(_with_xp(400), 9, 1), 9, {Missions.GAME: 1})
	p.uid = "6f1c2a9e-3b7d-4c55-8e21-0a9b8c7d6e5f"
	p = DailyGift.claim(Progression.grant_xp(p, 500), 9)
	p.vault_coins = 50
	p.owned.append("neon")
	var back := Profile.from_dict(JSON.parse_string(JSON.stringify(p.to_dict())))
	expect_eq(back.to_dict(), p.to_dict())


func test_store_items_cost_their_price_once() -> void:
	var p := Profile.new()
	# While every table is free for testing, start from a player who lacks them.
	p.owned.erase("pirate-cove")
	p.coins = 4000
	var bought := Progression.buy(p, "pirate-cove")
	expect_eq(bought.coins, 0)
	expect_true(bought.owns("pirate-cove"))
	expect_null(Progression.buy(bought, "pirate-cove"), "already owned")
	var poor := Profile.new()
	poor.owned.erase("volcano-forge")
	expect_null(Progression.buy(poor, "volcano-forge"), "not enough gems")
	expect_null(Progression.buy(Profile.new(), "royal"), "480 gems; a new player has 20")
	var rich := Profile.new()
	rich.gems = 480
	expect_eq(Progression.buy(rich, "royal").gems, 0, "former pass items are sold at spec prices")
	expect_eq(Progression.equip(bought, "pirate-cove").table, "pirate-cove")


func test_every_store_table_has_a_board() -> void:
	for id in Cosmetics.ids_of(Cosmetics.TABLE):
		if id != Cosmetics.CLASSIC_TABLE:
			expect_true(Themes3D.has_theme(id) or PaintedThemes.has_theme(id), id)


func test_names_are_tidied_and_never_empty() -> void:
	expect_eq(Profile.clean_name("  Arjun   Rao "), "Arjun Rao")
	expect_eq(Profile.clean_name("   "), Profile.DEFAULT_NAME)
	expect_eq(Profile.clean_name("A very long name that keeps going").length(), Profile.MAX_NAME)
	var renamed := Progression.rename(Profile.new(), "Neha")
	expect_eq(renamed.name, "Neha")


func test_a_signature_pawn_is_bought_then_equipped() -> void:
	var p := Profile.new()
	expect_eq(p.pawn, Cosmetics.DEFAULT_PAWN)
	expect_null(Progression.equip(p, "emerald-crown"), "not owned yet")
	p.coins = 5000
	var bought := Progression.buy(p, "emerald-crown")
	expect_true(bought != null)
	expect_eq(Progression.equip(bought, "emerald-crown").pawn, "emerald-crown")


func test_name_streak_and_pawn_survive_a_save_round_trip() -> void:
	var p := Profile.new()
	p.name = "Arjun Rao"
	p.games = 5
	p.wins = 4
	p.win_streak = 2
	p.best_streak = 3
	p.owned.append("gold-crown")
	p.pawn = "gold-crown"
	var back := Profile.from_dict(p.to_dict())
	expect_eq(back.name, "Arjun Rao")
	expect_eq(back.win_streak, 2)
	expect_eq(back.best_streak, 3)
	expect_eq(back.pawn, "gold-crown")


func test_an_old_save_keeps_its_spin_streak() -> void:
	var p := Profile.from_dict({"daily_day": 20750, "daily_streak": 4})
	expect_eq([p.spin_day, p.spin_streak], [20750, 4])
	expect_eq(LuckySpin.streak_on(p, 20751), 5)


func test_a_new_player_starts_with_the_spec_wallet() -> void:
	var p := Profile.new()
	expect_eq([p.coins, p.gems, p.xp], [1000, 20, 0])
