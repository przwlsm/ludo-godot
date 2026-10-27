extends TestSuite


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


func test_every_pass_item_is_a_real_cosmetic() -> void:
	for tier in range(1, RoyalPass.TIERS + 1):
		for royal in [false, true]:
			var reward := RoyalPass.reward(tier, royal)
			if reward.kind == Reward.ITEM:
				expect_true(Cosmetics.is_known(reward.item_id), reward.item_id)
			else:
				expect_true(reward.amount > 0)


func test_a_win_pays_more_than_a_loss() -> void:
	var none := MatchStats.new()
	var win := Progression.match_reward(1, 4, none)
	var second := Progression.match_reward(2, 4, none)
	var last := Progression.match_reward(4, 4, none)
	expect_true(win.xp > second.xp and second.xp > last.xp)
	expect_eq(Progression.match_reward(2, 2, none).xp, Progression.PLAYED_XP, "2nd of 2 is last")


func test_captures_and_coins_home_add_xp() -> void:
	var plain := Progression.match_reward(3, 4, MatchStats.new())
	var busy := Progression.match_reward(3, 4, MatchStats.new(2, 3, 1))
	expect_eq(busy.xp - plain.xp, 2 * Progression.XP_PER_SIX + 3 * Progression.XP_PER_CAPTURE + Progression.XP_PER_COIN_HOME)


func test_apply_match_counts_the_game_and_never_changes_the_input() -> void:
	var before := Profile.new()
	var after := Progression.apply_match(before, Progression.match_reward(1, 2, MatchStats.new()))
	expect_eq(before.games, 0)
	expect_eq(after.games, 1)
	expect_eq(after.wins, 1)
	expect_eq(after.pass_xp, Progression.WIN_XP)


func test_a_tier_is_claimed_once_and_only_when_reached() -> void:
	var p := _with_xp(RoyalPass.TIER_XP)
	expect_null(Progression.claim_tier(p, 2, false), "tier 2 not reached")
	var claimed := Progression.claim_tier(p, 1, false)
	expect_eq(claimed.coins, p.coins + RoyalPass.reward(1, false).amount)
	expect_null(Progression.claim_tier(claimed, 1, false), "already claimed")


func test_the_royal_track_needs_the_royal_pass() -> void:
	var p := _with_xp(RoyalPass.TIER_XP)
	expect_null(Progression.claim_tier(p, 1, true))
	p.gems = RoyalPass.ROYAL_GEMS
	var royal := Progression.unlock_royal(p)
	expect_eq(royal.gems, 0)
	var claimed := Progression.claim_tier(royal, 1, true)
	expect_true(claimed.owns(RoyalPass.ROYAL_ITEMS[1]))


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


func test_buying_a_tier_spends_coins() -> void:
	var p := Profile.new()
	p.coins = RoyalPass.TIER_COINS
	var next := Progression.buy_tier(p)
	expect_eq(next.coins, 0)
	expect_eq(next.pass_xp, RoyalPass.TIER_XP)
	expect_null(Progression.buy_tier(next), "out of coins")


func test_one_spin_a_day_with_a_streak_bonus_on_day_seven() -> void:
	var p := Profile.new()
	var day1 := LuckySpin.spin(p, 100, 0)
	expect_eq(day1.coins, p.coins + LuckySpin.SLOTS[0].amount)
	expect_eq(day1.daily_streak, 1)
	expect_null(LuckySpin.spin(day1, 100, 0), "twice on one day")
	var streak := day1
	for day in range(101, 107):
		streak = LuckySpin.spin(streak, day, 2)
	expect_eq(streak.daily_streak, 7)
	expect_eq(streak.gems, p.gems + 6 * LuckySpin.SLOTS[2].amount + LuckySpin.STREAK_GEMS)
	expect_eq(LuckySpin.spin(streak, 120, 0).daily_streak, 1, "a missed day resets")


func test_the_wheel_lands_by_weight() -> void:
	expect_eq(LuckySpin.pick(SequenceRandom.new([1] as Array[int])), 0)
	var total := 0
	for slot in LuckySpin.SLOTS:
		total += slot.weight
	expect_eq(LuckySpin.pick(SequenceRandom.new([total] as Array[int])), LuckySpin.SLOTS.size() - 1, "the jackpot is the last ticket")


func test_an_xp_slot_fills_the_pass() -> void:
	expect_eq(LuckySpin.spin(Profile.new(), 1, 4).pass_xp, 80)


func test_missions_count_matches_and_pay_once() -> void:
	var day := 500
	var today := Missions.for_day(day)
	expect_eq(today.size(), Missions.PER_DAY)
	var ids := today.map(func(m: Dictionary) -> String: return m.id)
	expect_eq(ids.size(), 3)
	expect_true(ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "three different missions")
	var counts := {"games": 9, "wins": 9, "sixes": 9, "captures": 9, "coins_home": 9, "big_wins": 9, "quick_wins": 9}
	var p := Missions.record(Profile.new(), day, counts)
	var id: String = today[0].id
	expect_eq(Missions.progress(p, day, id), today[0].target, "capped at the target")
	var paid := Missions.claim(p, day, id)
	expect_eq(paid.coins, p.coins + today[0].coins)
	expect_null(Missions.claim(paid, day, id), "claimed once")
	expect_eq(Missions.progress(Missions.start_day(paid, day + 1), day + 1, id), 0, "a new day starts over")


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
	var p := Missions.record(LuckySpin.spin(_with_xp(400), 9, 1), 9, {"games": 1})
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
	expect_null(Progression.buy(Profile.new(), "royal"), "pass items are not sold")
	expect_eq(Progression.equip(bought, "pirate-cove").table, "pirate-cove")


func test_every_store_table_has_a_board() -> void:
	for id in Cosmetics.ids_of(Cosmetics.TABLE):
		if id != Cosmetics.CLASSIC_TABLE:
			expect_true(Themes3D.has_theme(id) or PaintedThemes.has_theme(id), id)


func test_wins_in_a_row_build_a_streak_and_a_loss_ends_it() -> void:
	var p := Profile.new()
	var win := MatchReward.new(1, 90, 150, 5)
	var loss := MatchReward.new(2, 30, 25, 0)
	p = Progression.apply_match(p, win)
	p = Progression.apply_match(p, win)
	p = Progression.apply_match(p, win)
	expect_eq(p.win_streak, 3)
	expect_eq(p.best_streak, 3)
	p = Progression.apply_match(p, loss)
	expect_eq(p.win_streak, 0)
	expect_eq(p.best_streak, 3, "the best streak is kept")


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
