extends LudoTestSuite


func test_smart_prefers_a_capture() -> void:
	var state := rolled(place(classic_game(), {"RED-0": 5, "RED-1": 20, "GREEN-0": 47}), 3)
	var move := HeuristicMoveStrategy.new().select_move(state, GameEngine.valid_moves(state))
	expect_eq(move.piece_id, "RED-0")


func test_smart_finishes_a_coin_before_advancing() -> void:
	var state := rolled(place(classic_game(), {"RED-0": 30, "RED-1": 54}), 3)
	var move := HeuristicMoveStrategy.new().select_move(state, GameEngine.valid_moves(state))
	expect_eq(move.piece_id, "RED-1")


func test_easy_picks_the_move_its_random_source_names() -> void:
	var state := rolled(place(classic_game(), {"RED-0": 5, "RED-1": 20}), 3)
	var moves := GameEngine.valid_moves(state)
	var easy := RandomMoveStrategy.new(SequenceRandom.new([1] as Array[int]))
	expect_eq(easy.select_move(state, moves), moves[1])
