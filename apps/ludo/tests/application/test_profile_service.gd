extends LudoTestSuite

## 2026-10-25 12:00 UTC: season 10 (October 2026).
const OCT_25 := 1792929600


func _service(store := MemoryStore.new(), unix := OCT_25) -> ProfileService:
	return ProfileService.new(store, FixedClock.new(unix), SequenceRandom.new([1] as Array[int]))


func test_seasons_follow_the_calendar_month() -> void:
	var service := _service()
	expect_eq(service.season(), 10)
	expect_eq(service.profile.season, 10)
	expect_eq(service.season_days_left(), 7)


func test_progress_is_saved_and_reloaded() -> void:
	var store := MemoryStore.new()
	var service := _service(store)
	expect_eq(service.next_spin_cost(), LuckySpin.FREE)
	expect_true(service.spin() >= 0)
	expect_eq(service.claim_gift(), {"coins": 100, "gems": 0}, "day 1 of the calendar")
	var again := _service(store)
	expect_eq(again.profile.spin_streak, 1)
	expect_eq(again.next_spin_cost(), LuckySpin.GEMS, "the free spin is used")
	expect_false(again.gift_available(), "the gift is claimed")
	expect_eq(again.profile.uid, service.profile.uid, "the id is kept")
	expect_eq(again.profile.uid.length(), 36)


func test_a_new_month_starts_a_new_season() -> void:
	var store := MemoryStore.new()
	var service := _service(store)
	service.update(func(p: Profile) -> Profile: return Progression.grant_xp(p, 600))
	var november := _service(store, OCT_25 + 8 * ProfileService.SECONDS_PER_DAY)
	expect_eq(november.profile.season, 11)
	expect_eq(november.profile.pass_xp, 0)


func test_recording_a_win_pays_the_winner() -> void:
	var service := _service()
	var state := classic_game()
	state.finished = true
	state.winner = "RED"
	var reward := service.record_match(state, "RED", MatchStats.new())
	expect_true(reward.won)
	expect_eq([reward.coins, reward.xp], [50, 40])
	expect_eq(service.profile.wins, 1)
	expect_eq(service.profile.pass_xp, 40)
	var local := service.record_match(state, "RED", MatchStats.new(), false)
	expect_eq([local.coins, local.xp], [0, 10], "pass and play pays 10 XP only")


func test_a_partner_of_the_winner_also_places_first() -> void:
	var state := classic_game(GameVariant.CLASSIC, true)
	state.finished = true
	state.winner = "RED"
	expect_eq(ProfileService.placement_of(state, "YELLOW"), 1)
	expect_true(ProfileService.placement_of(state, "GREEN") > 1)


func test_claiming_emits_changed_and_returns_the_reward() -> void:
	var service := _service()
	var events := [0]
	service.changed.connect(func(_p: Profile) -> void: events[0] += 1)
	service.profile.pass_xp = RoyalPass.TIER_XP
	var rewards := service.claim_tier(1, false)
	expect_eq(rewards.size(), 1)
	expect_eq(rewards[0].amount, 90)
	expect_eq(events[0], 1)
	expect_true(service.claim_tier(1, false).is_empty())


func test_the_recorder_counts_one_seats_sixes_captures_and_coins_home() -> void:
	var colors: Array[String] = ["RED", "YELLOW"]
	var state := GameEngine.create_game(colors)
	state = place(state, {"RED-0": 52, "YELLOW-0": 40})
	var session := GameSession.new(
		state, {"RED": HumanController.new(), "YELLOW": HumanController.new()}, SequenceRandom.new([5] as Array[int])
	)
	var recorder := MatchRecorder.new(session, "RED")
	session.start()
	session.roll()
	session.advance()
	expect_eq(recorder.stats.coins_home, 1)
	expect_eq(recorder.stats.sixes, 0)
