extends MossTestSuite
## Solution counter, generator, grader and the bank line format.


func test_counter_finds_the_known_solution() -> void:
	var found := SolutionCounter.new(small_puzzle(false)).solutions(10)
	expect_true(found.has(PackedInt32Array(SOLUTION)))


func test_counter_stops_at_the_limit() -> void:
	var open := PackedInt32Array()
	for cell in 36:
		open.append(cell / 6)  # six row-shaped regions: many solutions
	expect_eq(SolutionCounter.count(Puzzle.new(6, 1, open), 2), 2)


func test_counter_handles_two_per_unit() -> void:
	var rows := PackedInt32Array()
	for cell in 64:
		rows.append(cell / 8)
	expect_eq(SolutionCounter.count(Puzzle.new(8, 2, rows), 1), 1)


func test_generator_makes_unique_solvable_puzzles() -> void:
	var grader := DifficultyGrader.new(HumanSolver.standard())
	var generator := PuzzleGenerator.new(SeededRandom.new(7), grader)
	for size in [5, 6]:
		var puzzle := generator.generate(size, 1, 4, 40)
		expect_true(puzzle != null, "%dx%d" % [size, size])
		if puzzle == null:
			continue
		expect_eq(SolutionCounter.count(puzzle, 2), 1, "unique")
		expect_true(puzzle.band >= 1 and puzzle.score > 0, "graded")
		expect_eq(puzzle.solution.size(), size)


func test_generator_makes_two_per_unit_puzzles() -> void:
	var grader := DifficultyGrader.new(HumanSolver.standard())
	var generator := PuzzleGenerator.new(SeededRandom.new(4242), grader)
	var puzzle := generator.generate(8, 1, 4, 40, 2)
	expect_true(puzzle != null, "an 8x8 with two per unit")
	if puzzle == null:
		return
	expect_eq(puzzle.k, 2)
	expect_eq(puzzle.solution.size(), 16, "two per row")
	expect_eq(SolutionCounter.count(puzzle, 2), 1, "unique")
	var board := BoardState.new(puzzle)
	for cell in puzzle.solution:
		board = board.with_cell(cell, CellState.PIECE)
	expect_true(Rules.is_solved(board), "its solution keeps every rule")
	for unit in puzzle.region_units():
		expect_true(_connected(puzzle, unit.cells), "region is one piece")


func test_generator_refuses_impossible_sizes() -> void:
	var generator := PuzzleGenerator.new(SeededRandom.new(1), DifficultyGrader.new(HumanSolver.standard()))
	expect_null(generator.generate(4, 1, 4, 5, 3), "K = 3 is beyond the codec")
	expect_null(generator.generate(11, 1, 4, 5), "bigger than 10x10")


func _connected(puzzle: Puzzle, cells: PackedInt32Array) -> bool:
	var members := {}
	for cell in cells:
		members[cell] = true
	var seen := {cells[0]: true}
	var queue: Array = [cells[0]]
	while not queue.is_empty():
		var cell: int = queue.pop_back()
		for next: int in [cell - puzzle.size, cell + puzzle.size, cell - 1 if cell % puzzle.size > 0 else -1, cell + 1 if cell % puzzle.size < puzzle.size - 1 else -1]:
			if members.has(next) and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen.size() == cells.size()


func test_same_seed_same_puzzle() -> void:
	var a := _generate(11)
	var b := _generate(11)
	expect_eq(PuzzleCodec.encode(a), PuzzleCodec.encode(b))


func test_codec_round_trip() -> void:
	var puzzle := small_puzzle().with_grade(2, 17)
	var line := PuzzleCodec.encode(puzzle)
	expect_eq(line, "5|1|2|17|%s|1,8,10,17,24" % REGIONS)
	var back := PuzzleCodec.decode(line)
	expect_eq(back.regions, puzzle.regions)
	expect_eq(back.solution, puzzle.solution)
	expect_eq(back.band, 2)


func test_codec_rejects_bad_lines() -> void:
	var good := "5|1|2|17|%s|1,8,10,17,24" % REGIONS
	expect_true(PuzzleCodec.decode(good) != null)
	var bad := [
		"",
		"5|1|2|17|%s" % REGIONS,  # missing field
		"99|1|2|17|%s|1,8,10,17,24" % REGIONS,  # size out of range
		"5|3|2|17|%s|1,8,10,17,24" % REGIONS,  # k out of range
		"5|1|9|17|%s|1,8,10,17,24" % REGIONS,  # band out of range
		"5|1|2|-4|%s|1,8,10,17,24" % REGIONS,  # negative score
		"5|1|2|x|%s|1,8,10,17,24" % REGIONS,  # not a number
		"5|1|2|17|%s|1,8,10,17,24" % REGIONS.replace("e", "z"),  # letter out of range
		"5|1|2|17|%s|1,8,10,17,24" % REGIONS.replace("e", "d"),  # a region missing
		"5|1|2|17|%s|1,8,10,17" % REGIONS,  # too few pieces
		"5|1|2|17|%s|1,8,10,17,99" % REGIONS,  # cell out of range
		"5|1|2|17|%s|1,1,10,17,24" % REGIONS,  # repeated cell
		"5|1|2|17|%s|0,8,10,17,24" % REGIONS,  # not a solution
		"5|1|2|17|%s|1,8,10,17,2.5" % REGIONS,  # not a whole number
	]
	for line: String in bad:
		expect_null(PuzzleCodec.decode(line), "accepted: %s" % line)


func test_economy_falls_back_on_bad_numbers() -> void:
	var rules := EconomyRules.from_dict({"solve_by_band": {"easy": "lots", "hard": 999999999}, "perfect_bonus": -3})
	expect_eq(rules.solve_reward(1, false), 10)
	expect_eq(rules.solve_reward(3, false), EconomyRules.MAX_REWARD)
	expect_eq(rules.solve_reward(2, true), 15)


func test_economy_perfect_bonus() -> void:
	var rules := EconomyRules.from_dict({})
	expect_eq(rules.solve_reward(1, true), 15)
	expect_eq(rules.solve_reward(4, true), 60)


func _generate(seed_value: int) -> Puzzle:
	var grader := DifficultyGrader.new(HumanSolver.standard())
	return PuzzleGenerator.new(SeededRandom.new(seed_value), grader).generate(5, 1, 4, 40)
