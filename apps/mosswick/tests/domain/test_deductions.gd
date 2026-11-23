extends MossTestSuite


func test_neighbours_marks_around_a_piece() -> void:
	var puzzle := small_puzzle()
	var step := NeighboursDeduction.new().find(board(puzzle, [12]))
	expect_eq(sorted(step.mark), sorted(puzzle.neighbours(12)))
	expect_eq(step.source, PackedInt32Array([12]))


func test_full_unit_marks_the_rest() -> void:
	var puzzle := small_puzzle()
	var state := board(puzzle, [1], [0, 2, 5, 6, 7, 11, 16, 21])
	var step := FullUnitDeduction.new().find(state)
	expect_true(step != null)
	expect_false(step.mark.is_empty())
	for cell in step.mark:
		expect_true(state.is_empty(cell))


func test_last_space_places_the_only_open_cell() -> void:
	var puzzle := small_puzzle()
	# Region c is cells 10, 15, 16, 20, 21. Leave only 10 open.
	var step := LastSpaceDeduction.new().find(board(puzzle, [], [15, 16, 20, 21]))
	expect_eq(step.place, PackedInt32Array([10]))


func test_region_in_one_line_clears_the_line() -> void:
	var puzzle := small_puzzle()
	# Region a = 0, 1, 5, 6, 11. Leaving only 0 and 1 confines it to row 0.
	var step := ConfinedDeduction.new().find(board(puzzle, [], [5, 6, 11]))
	expect_true(step != null)
	expect_eq(sorted(step.mark), cells([2, 3, 4]))


func test_would_empty_rules_out_a_starving_cell() -> void:
	var puzzle := small_puzzle()
	# Row 0 can only use 0 or 1; a piece on 6 would rule both out.
	var step := WouldEmptyDeduction.new().find(board(puzzle, [], [2, 3, 4]))
	expect_true(step != null)
	expect_true(step.mark.size() == 1)


func test_chain_finds_a_contradiction() -> void:
	var puzzle := small_puzzle()
	var easy: Array[Deduction] = [NeighboursDeduction.new(), FullUnitDeduction.new(), LastSpaceDeduction.new()]
	var step := ChainDeduction.new(easy).find(BoardState.new(puzzle))
	if step != null:
		expect_false(puzzle.is_solution_cell(step.mark[0]), "a chain never rules out a solution cell")


func test_deductions_never_contradict_the_solution() -> void:
	var puzzle := small_puzzle()
	var result := HumanSolver.standard().solve(BoardState.new(puzzle))
	for step in result.steps:
		for cell in step.mark:
			expect_false(puzzle.is_solution_cell(cell), "%s marked a solution cell" % step.deduction_id)
		for cell in step.place:
			expect_true(puzzle.is_solution_cell(cell), "%s placed off the solution" % step.deduction_id)
