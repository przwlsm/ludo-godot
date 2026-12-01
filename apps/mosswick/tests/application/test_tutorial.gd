extends MossTestSuite


func _lessons() -> Array[Lesson]:
	return Lesson.list_from(Catalog.read_json("res://data/tutorial.json"))


func test_every_lesson_loads() -> void:
	expect_eq(_lessons().size(), 3, "three lessons, one rule each")


func test_each_lesson_has_one_answer_and_a_clean_start() -> void:
	for lesson in _lessons():
		expect_eq(SolutionCounter.count(lesson.puzzle), 1, "%s has exactly one solution" % lesson.title)
		expect_true(Rules.conflicts(lesson.start_state()).is_empty(), "%s starts without a rule break" % lesson.title)
		expect_false(Rules.is_broken(lesson.start_state()), "%s can still be finished" % lesson.title)


func test_each_lesson_is_solved_by_placing_the_missing_pieces() -> void:
	for lesson in _lessons():
		var session := PuzzleSession.new(lesson.puzzle, lesson.start_state(), lesson.pieces)
		session.tap_places = true
		for cell in lesson.puzzle.solution:
			if not session.state.is_piece(cell):
				session.tap(cell)
		expect_true(session.is_solved, "%s solves" % lesson.title)


func test_given_pieces_are_locked_and_restart_keeps_them() -> void:
	var lesson := _lessons()[0]
	var session := PuzzleSession.new(lesson.puzzle, lesson.start_state(), lesson.pieces)
	session.tap(lesson.pieces[0])
	expect_true(session.state.is_piece(lesson.pieces[0]), "a given piece can't be tapped away")
	session.tap(20)
	session.restart()
	expect_true(session.state.equals(lesson.start_state()), "restart goes back to the lesson's start")


func test_a_lesson_whose_givens_contradict_its_solution_is_dropped() -> void:
	var bad := {"puzzle": "5|1|1|0|aabbbaabbecaddeccddeccdee|1,8,10,17,24", "pieces": [0]}
	expect_null(Lesson.from_dict(bad))
	expect_null(Lesson.from_dict({"puzzle": "nonsense"}))


func test_words_fill_in_the_piece_names() -> void:
	expect_eq(Lesson.words("{Pieces} love {piece} hats, {pieces}!", "panda", "pandas"), "Pandas love panda hats, pandas!")


func test_following_the_nudges_solves_every_lesson() -> void:
	for lesson in _lessons():
		expect_true(lesson.hint != "", "%s has its own hint words" % lesson.title)
		var session := PuzzleSession.new(lesson.puzzle, lesson.start_state(), lesson.pieces)
		session.tap_places = true
		for step in lesson.puzzle.cell_count():
			var nudge := lesson.nudge(session.state)
			if nudge.is_empty():
				break
			expect_true(nudge.has("place"), "%s: a clean board only ever asks to place" % lesson.title)
			session.tap(nudge.place)
		expect_true(session.is_solved, "%s: doing what the glowing tiles say solves it" % lesson.title)
		expect_eq(lesson.nudge(session.state), {}, "%s: nothing to nudge once solved" % lesson.title)


func test_a_wrong_piece_is_nudged_away_first() -> void:
	var lesson := _lessons()[2]
	var wrong := -1
	for cell in lesson.puzzle.cell_count():
		if not lesson.puzzle.is_solution_cell(cell):
			wrong = cell
			break
	var state := lesson.start_state().with_cell(wrong, CellState.PIECE)
	expect_eq(lesson.nudge(state), {"remove": wrong}, "clear the wrong piece before placing the next")
