extends MossTestSuite
## Shaped boards: cells outside the outline are OFF and play no part, and
## every shape the game ships makes fair puzzles (one answer, logic only).


func _shapes() -> Array[BoardShape]:
	return BoardShape.list_from(Catalog.read_json("res://data/shapes.json"))


## A 5×5 board with its corners switched off (a plus-ish octagon).
func _cornered() -> Puzzle:
	var rows := [".###.", "#####", "#####", "#####", ".###."]
	var shape := BoardShape.from_rows("corners", "Corners", rows)
	var generator := PuzzleGenerator.new(SeededRandom.new(5), DifficultyGrader.new(HumanSolver.standard()))
	return generator.generate(5, 1, 4, 60, 1, shape.mask)


func test_off_cells_belong_to_nothing() -> void:
	var puzzle := _cornered()
	expect_true(puzzle != null, "a cornered 5x5 generates")
	if puzzle == null:
		return
	expect_true(puzzle.is_shaped())
	expect_false(puzzle.is_on(0))
	expect_eq(puzzle.neighbours(0).size(), 0, "an OFF cell touches nothing")
	expect_false(puzzle.neighbours(1).has(0), "no cell counts an OFF cell as a neighbour")
	expect_eq(puzzle.units_of(0), [])
	expect_eq(puzzle.rows()[0].cells, PackedInt32Array([1, 2, 3]), "a row lists only its cells on the board")
	expect_eq(puzzle.columns()[0].cells, PackedInt32Array([5, 10, 15]))
	var board := BoardState.new(puzzle)
	expect_eq(board.at(0), CellState.OFF)
	expect_false(board.is_empty(24), "deductions never see an OFF cell as open")


func test_play_ignores_off_cells() -> void:
	var puzzle := _cornered()
	if puzzle == null:
		return
	var session := PuzzleSession.new(puzzle)
	session.tap(0)
	expect_eq(session.state.at(0), CellState.OFF, "tapping outside the outline does nothing")
	for cell in puzzle.solution:
		session.tap_places = true
		session.tap(cell)
	expect_true(session.is_solved, "the solution solves a shaped board")


func test_every_shipped_shape_is_usable() -> void:
	var shapes := _shapes()
	expect_eq(shapes.size(), 4, "heart, diamond, leaf, mosscap")
	for shape in shapes:
		expect_true(BoardShape.is_playable(shape.mask, shape.size, 1), shape.id)


func test_every_shape_makes_fair_puzzles() -> void:
	var grader := DifficultyGrader.new(HumanSolver.standard())
	var seed_value := 300
	for shape in _shapes():
		seed_value += 1
		var generator := PuzzleGenerator.new(SeededRandom.new(seed_value), grader)
		var puzzle := generator.generate(shape.size, 1, 4, 60, 1, shape.mask)
		expect_true(puzzle != null, "%s generates" % shape.id)
		if puzzle == null:
			continue
		expect_eq(SolutionCounter.count(puzzle, 3), 1, "%s has exactly one answer" % shape.id)
		for cell in puzzle.solution:
			expect_true(shape.is_on(cell), "%s: no piece outside the outline" % shape.id)
		for cell in puzzle.cell_count():
			expect_eq(puzzle.is_on(cell), shape.is_on(cell), "%s: the outline is kept" % shape.id)
		expect_true(puzzle.band >= 1, "%s is solved by logic alone (graded)" % shape.id)
		var again := PuzzleCodec.decode(PuzzleCodec.encode(puzzle))
		expect_true(again != null and again.regions == puzzle.regions and again.solution == puzzle.solution, "%s survives the bank format" % shape.id)


func test_the_counter_never_uses_off_cells() -> void:
	var puzzle := _cornered()
	if puzzle == null:
		return
	# Every answer the counter finds (up to five) stays inside the outline.
	for found in SolutionCounter.new(puzzle).solutions(5):
		for cell in found:
			expect_true(puzzle.is_on(cell))


func test_bad_shapes_are_refused() -> void:
	expect_null(BoardShape.from_rows("x", "X", ["####", "####", "####"]), "not square")
	expect_null(BoardShape.from_rows("x", "X", ["####", "....", "####", "####"]), "an empty row can't hold a piece")
	expect_null(BoardShape.from_rows("x", "X", ["##..", "##..", "..##", "..##"]), "two islands")
	expect_null(BoardShape.from_rows("x", "X", ["#?##", "####", "####", "####"]), "unknown letters")
	expect_null(BoardShape.from_rows("x", "X", ["#..#", "####", "####", "####"], 2), "a line too short for two pieces")


func test_the_codec_checks_shaped_lines() -> void:
	var puzzle := _cornered()
	if puzzle == null:
		return
	var line := PuzzleCodec.encode(puzzle)
	expect_true(line.split("|")[4].begins_with("."), "OFF cells are written as dots")
	var parts := line.split("|")
	var cells := parts[5].split(",")
	cells[0] = "0"  # move a piece outside the outline
	parts[5] = ",".join(cells)
	expect_null(PuzzleCodec.decode("|".join(parts)), "a piece outside the outline is refused")
	expect_true(PuzzleCodec.decode(PuzzleCodec.encode(PuzzleCodec.decode("5|1|1|10|aabbbacbbbccdbecddeecddee|1,8,10,17,24"))) != null, "square lines still decode")


func _event(day: int, store := MemoryStore.new(), progress: Progress = null) -> WeekendEvent:
	var shapes := BoardShape.list_from(Catalog.read_json("res://data/shapes.json"))
	var wallet := Wallet.new(store, 0)
	return WeekendEvent.new(store, func() -> int: return day, progress if progress != null else Progress.new(store), wallet, EconomyRules.new(), shapes, 156)


func test_the_weekend_garden_opens_on_weekends_only() -> void:
	# Day 20000 was Friday 4 October 2024: +1 Saturday, +2 Sunday, +3 Monday.
	expect_eq(WeekendEvent.weekday_of(20000), 4, "Friday (Monday is 0)")
	expect_false(_event(20000).active(), "Friday")
	expect_true(_event(20001).active(), "Saturday")
	expect_true(_event(20002).active(), "Sunday")
	expect_false(_event(20003).active(), "Monday")
	expect_eq(_event(20001).levels(), _event(20002).levels(), "the same three all weekend")
	expect_true(_event(20001).levels() != _event(20008).levels(), "new puzzles next weekend")


func test_the_weekend_bonus_pays_once() -> void:
	var store := MemoryStore.new()
	var progress := Progress.new(store)
	var event := _event(20001, store, progress)
	expect_false(event.can_claim(), "nothing solved yet")
	for level in event.levels():
		progress.record(WeekendEvent.POOL, level, true, 3)
		event.note_solved(level)
	expect_true(event.can_claim())
	expect_eq(event.claim(), {"acorns": 100, "lamps": 2})
	expect_eq(event.claim(), {}, "once per weekend")
	expect_false(_event(20002, store, progress).can_claim(), "Sunday is the same weekend: no second bonus")
	expect_false(_event(20008, store, progress).can_claim(), "next weekend's puzzles aren't solved yet")


func test_the_weekend_bonus_cant_be_farmed_with_the_date() -> void:
	var store := MemoryStore.new()
	var progress := Progress.new(store)
	var later := _event(20008, store, progress)
	for level in later.levels():
		progress.record(WeekendEvent.POOL, level, true, 3)
		later.note_solved(level)
	expect_eq(later.claim(), {"acorns": 100, "lamps": 2})
	var earlier := _event(20001, store, progress)
	for level in earlier.levels():
		earlier.note_solved(level)
	expect_false(earlier.can_claim(), "setting the date back never pays an older weekend")
	# A year on, the pool repeats: old solves don't count, only this weekend's.
	var next_year := _event(20008 + 364, store, progress)
	expect_eq(next_year.levels(), later.levels(), "the pool came round again")
	expect_eq(next_year.solved_count(), 0, "last year's solves don't count")
	expect_false(next_year.can_claim())
	expect_false(_event(20003, store, progress).active(), "Monday")
	_event(20003, store, progress).note_solved(later.levels()[0])
	expect_eq(_event(20008 + 364, store, progress).solved_count(), 0, "a solve off the weekend isn't noted")


func test_every_weekend_puzzle_is_a_fair_shape() -> void:
	var bank := FilePuzzleBank.new()
	var count := bank.level_count(WeekendEvent.POOL)
	expect_eq(count, 156, "a year of weekends, three each")
	for level in [0, 1, 2, 77, 155]:
		var puzzle := bank.puzzle(WeekendEvent.POOL, level)
		expect_true(puzzle != null and puzzle.is_shaped(), "weekend puzzle %d is shaped" % level)
		if puzzle != null:
			expect_eq(SolutionCounter.count(puzzle, 2), 1, "weekend puzzle %d has one answer" % level)
