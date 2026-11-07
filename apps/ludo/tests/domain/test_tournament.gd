extends LudoTestSuite


func _state(points := 0, games := 0, division := 1) -> TournamentState:
	var s := TournamentState.new()
	s.week = 2900
	s.points = points
	s.games = games
	s.division = division
	s.best_division = division
	return s


func test_wins_score_three_and_losses_one() -> void:
	var s := WeeklyTournament.record_match(_state(), true)
	s = WeeklyTournament.record_match(s, false)
	expect_eq(s.points, 4)
	expect_eq(s.games, 2)
	expect_eq(s.wins, 1)


func test_rivals_are_the_same_every_time_and_grow_over_the_week() -> void:
	var early := WeeklyTournament.rivals(2900, 2, 0.2)
	var again := WeeklyTournament.rivals(2900, 2, 0.2)
	var late := WeeklyTournament.rivals(2900, 2, 1.0)
	expect_eq(early, again)
	expect_eq(early.size(), WeeklyTournament.RIVALS)
	for i in early.size():
		expect_true(late[i].points >= early[i].points)


func test_the_board_is_sorted_and_includes_the_player() -> void:
	var board := WeeklyTournament.standings(_state(500, 100), 0.5)
	expect_eq(board.size(), WeeklyTournament.RIVALS + 1)
	expect_true(board[0].you, "500 points leads")
	for i in range(1, board.size()):
		expect_true(board[i - 1].points >= board[i].points)


func test_a_big_week_promotes_and_pays_promotion_gems() -> void:
	var s := WeeklyTournament.settle(_state(40, 12, 1), 2901)
	expect_eq(s.division, 2)
	expect_eq(s.best_division, 2)
	expect_eq(s.points, 0)
	expect_eq(s.last.rank, 1)
	expect_eq(s.last.gems, 60 + WeeklyTournament.PROMOTION_GEMS[1])


func test_a_quiet_week_relegates_and_an_idle_week_just_rolls_over() -> void:
	expect_eq(WeeklyTournament.settle(_state(2, 2, 3), 2901).division, 2)
	var idle := WeeklyTournament.settle(_state(0, 0, 3), 2901)
	expect_eq(idle.division, 3)
	expect_true(idle.last.is_empty())


func test_last_weeks_prize_is_claimed_once() -> void:
	var s := WeeklyTournament.settle(_state(40, 12), 2901)
	var claimed := WeeklyTournament.claim(s)
	expect_eq(claimed[1][0].amount, 3000)
	expect_true(WeeklyTournament.claim(claimed[0]).is_empty())


func test_the_service_rolls_the_week_and_pays_into_the_profile() -> void:
	var store := MemoryStore.new()
	var clock := FixedClock.new(1792929600)
	var profiles := ProfileService.new(store, clock)
	var service := TournamentService.new(store, clock, profiles)
	for i in 10:
		service.record_match(true)
	clock.unix += TournamentService.SECONDS_PER_WEEK
	expect_true(service.rank() > 1, "rivals are ahead in a fresh week")
	expect_eq(service.state.points, 0, "the new week starts from zero")
	expect_eq(service.state.last.rank, 1, "30 points topped last week")
	var coins := profiles.profile.coins
	var paid := service.claim()
	expect_false(paid.is_empty())
	expect_eq(profiles.profile.coins, coins + paid[0].amount)
