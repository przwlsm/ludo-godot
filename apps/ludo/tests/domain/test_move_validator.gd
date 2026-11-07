extends LudoTestSuite


func test_coins_leave_the_yard_only_on_a_six() -> void:
	var state := classic_game()
	expect_true(GameEngine.valid_moves(rolled(state, 5)).is_empty())
	var moves := GameEngine.valid_moves(rolled(state, 6))
	expect_eq(moves.size(), 4)
	expect_eq(moves[0].to_progress, 1)


func test_yard_coins_count_as_one_choice() -> void:
	var moves := GameEngine.valid_moves(rolled(classic_game(), 6))
	expect_eq(MoveValidator.distinct_moves(moves).size(), 1)


func test_landing_on_a_lone_opponent_captures_it() -> void:
	# Red at square 4 (progress 5) rolls 3 -> square 7. Green at progress 47 is square 7.
	var state := place(classic_game(), {"RED-0": 5, "GREEN-0": 47})
	var move := move_of(GameEngine.valid_moves(rolled(state, 3)), "RED-0")
	expect_eq(move.captured_ids, ["GREEN-0"] as Array[String])


func test_safe_squares_never_capture() -> void:
	# Square 8 is Red's star. Green at progress 48 sits on it.
	var state := place(classic_game(), {"RED-0": 5, "GREEN-0": 48})
	var move := move_of(GameEngine.valid_moves(rolled(state, 4)), "RED-0")
	expect_true(move.captured_ids.is_empty())


func test_two_opponent_coins_block_the_square() -> void:
	var state := place(classic_game(), {"RED-0": 5, "GREEN-0": 47, "GREEN-1": 47})
	expect_null(move_of(GameEngine.valid_moves(rolled(state, 3)), "RED-0"))


func test_own_coins_may_stack() -> void:
	var state := place(classic_game(), {"RED-0": 5, "RED-1": 8})
	expect_true(move_of(GameEngine.valid_moves(rolled(state, 3)), "RED-0") != null)


func test_finishing_needs_an_exact_roll() -> void:
	var state := place(classic_game(), {"RED-0": 55})
	expect_null(move_of(GameEngine.valid_moves(rolled(state, 3)), "RED-0"))
	expect_eq(move_of(GameEngine.valid_moves(rolled(state, 2)), "RED-0").to_progress, 57)
