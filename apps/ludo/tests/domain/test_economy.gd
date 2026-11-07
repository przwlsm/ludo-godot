extends LudoTestSuite
## The spec economy (docs/game-spec.md sections 4, 6 and 7), checked against the
## spec's own numbers and the server functions they mirror.

const UID := "6f1c2a9e-3b7d-4c55-8e21-0a9b8c7d6e5f"
## 2026-10-25 as a day number.
const DAY := 20751


func _rich() -> Profile:
	var p := Profile.new()
	p.uid = UID
	p.gems = 100
	return p


# ---------- levels ----------

func test_the_level_curve_matches_the_spec() -> void:
	expect_eq(Leveling.info(0), {"level": 1, "into": 0, "need": 100})
	expect_eq(Leveling.info(99).level, 1)
	expect_eq(Leveling.info(100), {"level": 2, "into": 0, "need": 140})
	expect_eq(Leveling.xp_for(10), 2340, "spec: level 10 = 2,340 XP")
	expect_eq(Leveling.xp_for(20), 8740, "spec: level 20 = 8,740 XP")
	expect_eq(Leveling.level_of(2340), 10)
	expect_eq(Leveling.level_of(2339), 9)


func test_each_level_reached_pays_coins_and_gems() -> void:
	expect_eq(Leveling.level_reward(2), {"coins": 140, "gems": 2})
	expect_eq(Leveling.level_reward(5), {"coins": 200, "gems": 12}, "every 5th level adds 10 gems")
	var p := Progression.grant_xp(Profile.new(), Leveling.xp_for(5))
	expect_eq(p.coins, Profile.START_COINS + 140 + 160 + 180 + 200)
	expect_eq(p.gems, Profile.START_GEMS + 2 + 2 + 2 + 12)


func test_xp_also_fills_the_season_and_the_piggy_bank() -> void:
	var p := Progression.grant_xp(Profile.new(), 40)
	expect_eq(p.xp, 40)
	expect_eq(p.pass_xp, 40)
	expect_eq(p.piggy_coins, 40)
	var full := Profile.new()
	full.piggy_coins = PiggyBank.CAP - 10
	expect_eq(Progression.grant_xp(full, 500).piggy_coins, PiggyBank.CAP, "the bank stops at 15,000")


func test_title_bands() -> void:
	expect_eq(Leveling.title(1), "Rookie")
	expect_eq(Leveling.title(5), "Roller")
	expect_eq(Leveling.title(10), "Pro Roller")
	expect_eq(Leveling.title(20), "Master")
	expect_eq(Leveling.title(31), "Grandmaster")


# ---------- daily gift and rescue ----------

func test_the_gift_calendar_climbs_and_a_missed_day_restarts_it() -> void:
	var p := Profile.new()
	var coins := []
	for d in 7:
		var before := p.coins
		p = DailyGift.claim(p, DAY + d)
		coins.append(p.coins - before)
	expect_eq(coins, DailyGift.CALENDAR)
	expect_eq(p.gems, Profile.START_GEMS + DailyGift.DAY_SEVEN_GEMS, "day 7 adds 25 gems")
	expect_null(DailyGift.claim(p, DAY + 6), "once a day")
	expect_eq(DailyGift.calendar_day(p, DAY + 7), 1, "after day 7 the calendar starts again")
	expect_eq(DailyGift.calendar_day(p, DAY + 9), 1, "a missed day restarts it")


func test_club_members_get_gems_with_every_gift() -> void:
	var p := Profile.new()
	p.club_until = DAY + 30
	expect_eq(DailyGift.claim(p, DAY).gems, p.gems + DailyGift.CLUB_GEMS)


func test_the_rescue_is_for_low_coins_once_a_day() -> void:
	var p := Profile.new()
	expect_null(Rescue.claim(p, DAY), "not while you have 100 or more")
	p.coins = 99
	var rescued := Rescue.claim(p, DAY)
	expect_eq(rescued.coins, 399)
	rescued.coins = 0
	expect_null(Rescue.claim(rescued, DAY), "once per day")
	expect_true(Rescue.claim(rescued, DAY + 1) != null)


# ---------- lucky spin ----------

func test_the_wheel_odds_match_the_server() -> void:
	var counts := [0, 0, 0, 0, 0, 0, 0]
	for roll in 100:
		counts[LuckySpin.slot_for(roll)] += 1
	expect_eq(counts, [35, 28, 17, 5, 5, 2, 8])
	expect_eq(LuckySpin.slot_for(34), 0)
	expect_eq(LuckySpin.slot_for(35), 1)
	expect_eq(LuckySpin.slot_for(92), 6, "80 XP is the last slot")


func test_four_spins_a_day_the_first_free_then_five_gems() -> void:
	var p := _rich()
	expect_eq(LuckySpin.next_cost(p, DAY), LuckySpin.FREE)
	p = LuckySpin.spin(p, DAY, 0)
	expect_eq(p.gems, 100, "the first spin is free")
	expect_eq(LuckySpin.next_cost(p, DAY), LuckySpin.GEMS)
	p = LuckySpin.spin(p, DAY, 0)
	p = LuckySpin.spin(p, DAY, 0)
	p = LuckySpin.spin(p, DAY, 0)
	expect_eq(p.gems, 100 - 3 * LuckySpin.EXTRA_GEMS)
	expect_eq(LuckySpin.next_cost(p, DAY), LuckySpin.NONE)
	expect_null(LuckySpin.spin(p, DAY, 0), "four a day")
	expect_eq(LuckySpin.next_cost(p, DAY + 1), LuckySpin.FREE, "a new day starts over")


func test_an_extra_spin_needs_five_gems_unless_an_ad_or_the_club_pays() -> void:
	var p := LuckySpin.spin(Profile.new(), DAY, 0)
	p.gems = 4
	expect_null(LuckySpin.spin(p, DAY, 0), "too few gems")
	var with_ad := AdRewards.claim(p, DAY, AdRewards.SPIN)
	expect_eq(LuckySpin.next_cost(with_ad, DAY), LuckySpin.AD)
	var spun := LuckySpin.spin(with_ad, DAY, 0)
	expect_eq(spun.gems, 4, "the ad credit paid")
	expect_eq(LuckySpin.next_cost(spun, DAY), LuckySpin.GEMS, "one credit, one spin")
	p.club_until = DAY
	expect_eq(LuckySpin.spin(p, DAY, 0).gems, 4, "free for Club members")


func test_the_spin_streak_pays_gems_every_seventh_day() -> void:
	var p := Profile.new()
	for d in 7:
		p = LuckySpin.spin(p, DAY + d, 0)
	expect_eq(p.spin_streak, 7)
	expect_eq(p.gems, Profile.START_GEMS + LuckySpin.STREAK_GEMS)
	expect_eq(LuckySpin.spin(p, DAY + 9, 0).spin_streak, 1, "a missed day resets")


func test_an_xp_slot_grants_xp() -> void:
	var p := LuckySpin.spin(Profile.new(), DAY, 6)
	expect_eq(p.xp, 80)
	expect_eq(p.pass_xp, 80)


# ---------- missions ----------

func test_missions_are_picked_like_the_server() -> void:
	# Expected ids computed from md5(uid || date || id), as todays_missions does.
	var ids := func(uid: String, day: int) -> Array:
		return Missions.for_day(uid, day).map(func(m: Dictionary) -> String: return m.id)
	expect_eq(ids.call(UID, DAY), ["win-online-1", "play-3", "beat-bot-2"])
	expect_eq(ids.call(UID, DAY + 1), ["spin-1", "sixes-5", "home-4"])
	expect_eq(ids.call("", DAY), ["spin-1", "sixes-5", "win-online-1"])


func test_dates_follow_the_calendar() -> void:
	expect_eq(UtcDay.date_string(0), "1970-01-01")
	expect_eq(UtcDay.date_string(DAY), "2026-10-25")
	expect_eq(UtcDay.date_string(11016), "2000-02-29")


func test_missions_fill_from_events_and_pay_once() -> void:
	var p := Missions.record(_rich(), DAY, {Missions.GAME: 1, Missions.WIN_BOT: 5})
	expect_eq(Missions.progress(p, DAY, "play-3"), 1)
	expect_eq(Missions.progress(p, DAY, "beat-bot-2"), 2, "capped at the target")
	expect_null(Missions.claim(p, DAY, "play-3"), "not finished")
	var paid := Missions.claim(p, DAY, "beat-bot-2")
	expect_eq(paid.coins, p.coins + 120)
	expect_eq(paid.xp, 40)
	expect_null(Missions.claim(paid, DAY, "beat-bot-2"), "claimed once")
	expect_null(Missions.claim(paid, DAY, "spin-1"), "not one of today's")


func test_a_spin_fills_the_spin_mission() -> void:
	var p := _rich()
	expect_eq(Missions.progress(LuckySpin.spin(p, DAY + 1, 0), DAY + 1, "spin-1"), 1)


# ---------- gems, ads, vault ----------

func test_gems_convert_in_bundles() -> void:
	var p := _rich()
	expect_null(GemExchange.convert(p, 7), "bundles of 10, 50 or 250")
	expect_null(GemExchange.convert(p, 250), "not enough gems")
	var next := GemExchange.convert(p, 50)
	expect_eq(next.gems, 50)
	expect_eq(next.coins, p.coins + 50 * GemExchange.RATE)


func test_ad_rewards_stop_at_their_daily_caps() -> void:
	var p := Profile.new()
	for i in AdRewards.CAPS[AdRewards.COIN]:
		p = AdRewards.claim(p, DAY, AdRewards.COIN)
	expect_eq(p.coins, Profile.START_COINS + 4 * AdRewards.COIN_AMOUNT)
	expect_null(AdRewards.claim(p, DAY, AdRewards.COIN), "4 a day")
	expect_true(AdRewards.claim(p, DAY + 1, AdRewards.COIN) != null)
	expect_null(AdRewards.claim(p, DAY, AdRewards.RESCUE_BOOST), "rescue first")
	p.coins = 0
	p = Rescue.claim(p, DAY)
	expect_eq(AdRewards.claim(p, DAY, AdRewards.RESCUE_BOOST).coins, Rescue.COINS + AdRewards.RESCUE_BOOST_AMOUNT)


func test_the_vault_pays_once_up_to_ten_thousand() -> void:
	var p := Profile.new()
	p.vault_coins = 200
	var claimed := GuestVault.claim(p)
	expect_eq(claimed.coins, p.coins + 200)
	expect_eq(claimed.vault_coins, 0)
	expect_null(GuestVault.claim(claimed), "once")
	expect_eq(GuestVault.deposit(Profile.new(), 20000).vault_coins, GuestVault.CLAIM_CAP)


func test_the_piggy_bank_opens_at_one_thousand() -> void:
	var p := Profile.new()
	p.piggy_coins = 999
	expect_null(PiggyBank.break_open(p))
	p.piggy_coins = 1500
	var opened := PiggyBank.break_open(p)
	expect_eq(opened.coins, p.coins + 1500)
	expect_eq(opened.piggy_coins, 0)


# ---------- offline matches ----------

func test_a_member_win_against_the_computer_pays_fifty_and_forty_xp() -> void:
	var settled := OfflineReward.settle(_rich(), DAY, true, true, MatchStats.new())
	var p: Profile = settled[0]
	var reward: MatchReward = settled[1]
	expect_eq([reward.coins, reward.xp, reward.vault, reward.capped], [50, 40, 0, false])
	expect_eq(p.coins, Profile.START_COINS + 50)
	expect_eq(p.xp, 40)
	expect_eq([p.games, p.wins, p.win_streak], [1, 1, 1])
	expect_eq(Missions.progress(p, DAY, "beat-bot-2"), 1)
	expect_eq(Missions.progress(p, DAY, "play-3"), 1)


func test_a_loss_pays_fifteen_xp_and_pass_and_play_ten() -> void:
	var loss: MatchReward = OfflineReward.settle(Profile.new(), DAY, false, true, MatchStats.new())[1]
	expect_eq([loss.coins, loss.xp], [0, 15])
	var local: MatchReward = OfflineReward.settle(Profile.new(), DAY, true, false, MatchStats.new())[1]
	expect_eq([local.coins, local.xp], [0, 10], "pass and play is not eligible")


func test_only_twenty_five_wins_a_day_pay_coins_and_the_result_says_so() -> void:
	var p := Profile.new()
	for i in OfflineReward.PAID_PER_DAY:
		p = OfflineReward.settle(p, DAY, true, true, MatchStats.new())[0]
	var settled := OfflineReward.settle(p, DAY, true, true, MatchStats.new())
	var reward: MatchReward = settled[1]
	expect_eq(reward.coins, 0, "the 26th win pays no coins")
	expect_true(reward.capped, "and the result screen is told")
	expect_eq(reward.xp, 40, "but still pays XP")
	expect_eq(OfflineReward.settle(settled[0], DAY + 1, true, true, MatchStats.new())[1].coins, 50, "a new day pays again")


func test_a_guest_win_fills_the_vault_under_the_same_cap() -> void:
	var settled := OfflineReward.settle(Profile.new(), DAY, true, true, MatchStats.new(), false)
	var p: Profile = settled[0]
	var reward: MatchReward = settled[1]
	expect_eq([reward.coins, reward.vault, reward.xp], [0, 50, 0])
	expect_eq(p.coins, Profile.START_COINS, "a guest has no wallet")
	expect_eq(p.vault_coins, 50)
	var local: MatchReward = OfflineReward.settle(Profile.new(), DAY, true, false, MatchStats.new(), false)[1]
	expect_eq(local.vault, 0, "pass and play pays a guest nothing (gap fixed)")
	var guest := p
	for i in OfflineReward.PAID_PER_DAY:
		guest = OfflineReward.settle(guest, DAY, true, true, MatchStats.new(), false)[0]
	expect_eq(guest.vault_coins, 50 * OfflineReward.PAID_PER_DAY, "capped at 25 a day (gap fixed)")


func test_match_stats_are_clamped_before_they_fill_missions() -> void:
	var p := Profile.new()
	p.uid = UID
	var settled: Profile = OfflineReward.settle(p, DAY + 1, false, true, MatchStats.new(50, 50, 50))[0]
	expect_eq(Missions.progress(settled, DAY + 1, "sixes-5"), 5, "8 sixes counted, capped at the target")
	expect_eq(settled.mission_progress.get("sixes-5", 0), 5)


func test_a_loss_ends_the_win_streak_but_keeps_the_best() -> void:
	var p := Profile.new()
	for i in 3:
		p = OfflineReward.settle(p, DAY, true, true, MatchStats.new())[0]
	p = OfflineReward.settle(p, DAY, false, true, MatchStats.new())[0]
	expect_eq([p.win_streak, p.best_streak], [0, 3])
