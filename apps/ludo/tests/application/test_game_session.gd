extends LudoTestSuite

var _events: Array[String] = []


func _session(rolls: Array[int], human_first := true) -> GameSession:
	var colors: Array[String] = ["RED", "YELLOW"]
	var state := GameEngine.create_game(colors)
	var controllers := {
		"RED": HumanController.new() if human_first else AIController.new(HeuristicMoveStrategy.new()),
		"YELLOW": AIController.new(HeuristicMoveStrategy.new()),
	}
	var session := GameSession.new(state, controllers, SequenceRandom.new(rolls))
	session.turn_started.connect(func(color: String) -> void: _events.append("turn " + color))
	session.rolled.connect(func(_color: String, value: int) -> void: _events.append("rolled %d" % value))
	session.turn_passed.connect(func(color: String) -> void: _events.append("passed " + color))
	session.moved.connect(func(move: Move, _b: GameState, _a: GameState) -> void: _events.append("moved " + move.piece_id))
	session.choice_needed.connect(func(_moves: Array[Move]) -> void: _events.append("choose"))
	return session


func test_computer_does_not_roll_for_a_person() -> void:
	var session := _session([3] as Array[int])
	session.start()
	session.advance()
	expect_eq(session.phase, GameSession.Phase.ROLL)


func test_a_roll_with_no_move_passes_to_the_next_seat() -> void:
	var session := _session([3] as Array[int])
	session.start()
	session.roll()
	session.advance()
	expect_eq(_events, ["turn RED", "rolled 3", "passed RED", "turn YELLOW"] as Array[String])


func test_a_single_choice_is_played_automatically() -> void:
	var session := _session([6] as Array[int])
	session.start()
	session.roll()
	session.advance()
	expect_eq(_events[-1], "moved RED-0")
	expect_eq(session.phase, GameSession.Phase.MOVED)


func test_a_person_with_real_choices_is_asked() -> void:
	var session := _session([6] as Array[int])
	session.state = place(session.state, {"RED-0": 5})
	session.start()
	session.roll()
	session.advance()
	expect_eq(_events[-1], "choose")
	expect_eq(session.phase, GameSession.Phase.CHOOSING)


func test_choose_rejects_a_move_that_was_not_offered() -> void:
	var session := _session([6] as Array[int])
	session.state = place(session.state, {"RED-0": 5})
	session.start()
	session.roll()
	session.advance()
	expect_false(session.choose(Move.new("RED-0", 5, 11)))
