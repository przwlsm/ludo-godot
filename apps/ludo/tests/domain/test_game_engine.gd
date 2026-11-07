extends LudoTestSuite


func test_create_game_rejects_bad_seats() -> void:
	var one: Array[String] = ["RED"]
	expect_null(GameEngine.create_game(one))
	var duplicate: Array[String] = ["RED", "RED"]
	expect_null(GameEngine.create_game(duplicate))


func test_rolling_twice_is_not_allowed() -> void:
	var random := SequenceRandom.new([4] as Array[int])
	var state := GameEngine.roll_dice(classic_game(), random)
	expect_eq(state.last_roll, 4)
	expect_null(GameEngine.roll_dice(state, random))


func test_rolling_never_changes_the_input_state() -> void:
	var start := classic_game()
	GameEngine.roll_dice(start, SequenceRandom.new([6] as Array[int]))
	expect_eq(start.last_roll, 0)


func test_no_move_passes_the_turn() -> void:
	var state := GameEngine.end_turn_without_move(rolled(classic_game(), 3))
	expect_eq(state.current_index, 1)
	expect_eq(state.last_roll, 0)


func test_a_six_earns_another_roll() -> void:
	var state := rolled(classic_game(), 6, 1)
	var next := GameEngine.apply_move(state, GameEngine.valid_moves(state)[0])
	expect_eq(next.current_index, 0)
	expect_eq(next.last_roll, 0)


func test_an_ordinary_move_passes_the_turn() -> void:
	var state := rolled(place(classic_game(), {"RED-0": 5}), 3)
	var next := GameEngine.apply_move(state, GameEngine.valid_moves(state)[0])
	expect_eq(next.current_index, 1)
	expect_eq(next.piece_by_id("RED-0").progress, 8)


func test_capture_sends_the_coin_home_and_earns_a_roll() -> void:
	var state := rolled(place(classic_game(), {"RED-0": 5, "GREEN-0": 47}), 3)
	var next := GameEngine.apply_move(state, move_of(GameEngine.valid_moves(state), "RED-0"))
	expect_eq(next.piece_by_id("GREEN-0").progress, 0)
	expect_eq(next.current_index, 0)


func test_three_sixes_void_the_turn() -> void:
	var state := rolled(place(classic_game(), {"RED-0": 5}), 6, 3)
	expect_true(GameEngine.valid_moves(state).is_empty())


func test_illegal_moves_are_rejected() -> void:
	var state := rolled(classic_game(), 3)
	expect_null(GameEngine.apply_move(state, Move.new("RED-0", 0, 3)))


func test_last_coin_home_wins() -> void:
	var state := rolled(place(classic_game(), {"RED-0": 57, "RED-1": 57, "RED-2": 57, "RED-3": 55}), 2)
	var next := GameEngine.apply_move(state, move_of(GameEngine.valid_moves(state), "RED-3"))
	expect_true(next.finished)
	expect_eq(next.winner, "RED")
