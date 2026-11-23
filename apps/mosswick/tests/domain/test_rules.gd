extends MossTestSuite


func test_units_cover_every_cell_three_times() -> void:
	var puzzle := small_puzzle()
	expect_eq(puzzle.units().size(), 15)
	for cell in puzzle.cell_count():
		var units: Array = puzzle.units_of(cell)
		expect_true(units[0].has(cell) and units[1].has(cell) and units[2].has(cell), "cell %d" % cell)


func test_neighbours_at_corner_edge_and_middle() -> void:
	var puzzle := small_puzzle()
	expect_eq(puzzle.neighbours(0).size(), 3)
	expect_eq(puzzle.neighbours(2).size(), 5)
	expect_eq(puzzle.neighbours(12).size(), 8)


func test_solution_is_solved() -> void:
	var puzzle := small_puzzle()
	expect_true(Rules.is_solved(board(puzzle, SOLUTION)))
	expect_false(Rules.is_solved(board(puzzle, SOLUTION.slice(0, 4))))


func test_touching_pieces_conflict() -> void:
	var puzzle := small_puzzle()
	expect_eq(Rules.conflicts(board(puzzle, [0, 6])), cells([0, 6]))


func test_two_in_a_row_conflict() -> void:
	var puzzle := small_puzzle()
	expect_eq(Rules.conflicts(board(puzzle, [0, 2])), cells([0, 2]))


func test_two_in_a_region_conflict() -> void:
	var puzzle := small_puzzle()
	# 0 and 11 are both in region a, not touching, different rows and columns.
	expect_eq(Rules.conflicts(board(puzzle, [0, 11])), cells([0, 11]))


func test_mistakes_are_wrong_pieces_and_wrong_leaves() -> void:
	var puzzle := small_puzzle()
	expect_eq(Rules.mistakes(board(puzzle, [0, 8], [1, 2])), cells([0, 1]))


func test_ruled_out_by_covers_neighbours_and_filled_units() -> void:
	var puzzle := small_puzzle()
	var out := sorted(Rules.ruled_out_by(BoardState.new(puzzle), 12))
	for cell in puzzle.neighbours(12):
		expect_true(out.has(cell), "neighbour %d" % cell)
	expect_true(out.has(10) and out.has(14) and out.has(2) and out.has(22), "row and column of 12")


func test_board_state_is_immutable() -> void:
	var puzzle := small_puzzle()
	var empty := BoardState.new(puzzle)
	var next := empty.with_cell(3, CellState.PIECE)
	expect_eq(empty.at(3), CellState.EMPTY)
	expect_eq(next.at(3), CellState.PIECE)


func test_broken_when_a_unit_is_starved() -> void:
	var puzzle := small_puzzle()
	var marks := [0, 1, 2, 3, 4]
	expect_true(Rules.is_broken(board(puzzle, [], marks)))
	expect_false(Rules.is_broken(BoardState.new(puzzle)))
