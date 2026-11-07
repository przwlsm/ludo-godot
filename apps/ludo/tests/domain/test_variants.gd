extends LudoTestSuite


func test_quick_one_coin_wins_with_the_first_coin_home() -> void:
	var state := rolled(place(classic_game(GameVariant.QUICK1), {"RED-0": 55}), 2)
	var next := GameEngine.apply_move(state, move_of(GameEngine.valid_moves(state), "RED-0"))
	expect_eq(next.winner, "RED")


func test_kill_and_go_locks_the_home_column_until_a_capture() -> void:
	var state := rolled(place(classic_game(GameVariant.KILL), {"RED-0": 50}), 3)
	expect_null(move_of(GameEngine.valid_moves(state), "RED-0"))
	state.hunters.append("RED")
	expect_true(move_of(GameEngine.valid_moves(state), "RED-0") != null)


func test_teams_never_capture_a_partner() -> void:
	# Yellow is Red's partner. Yellow at progress 34 is square 7.
	var state := rolled(place(classic_game(GameVariant.CLASSIC, true), {"RED-0": 5, "YELLOW-0": 34}), 3)
	var move := move_of(GameEngine.valid_moves(state), "RED-0")
	expect_true(move.captured_ids.is_empty())


func test_points_scores_steps_and_ends_after_every_turn() -> void:
	var state := place(classic_game(GameVariant.POINTS), {"RED-0": 5})
	state.turns = state.turn_limit * 4 - 1
	var next := GameEngine.apply_move(rolled(state, 3), move_of(GameEngine.valid_moves(rolled(state, 3)), "RED-0"))
	expect_eq(next.scores[0], 3)
	expect_true(next.finished)
	expect_eq(next.winner, "RED")


func test_points_is_never_played_in_teams() -> void:
	expect_false(classic_game(GameVariant.POINTS, true).teams)
