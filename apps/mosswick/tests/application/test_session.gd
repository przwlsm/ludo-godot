extends MossTestSuite


func test_tap_cycles_empty_leaf_piece() -> void:
	var session := _session()
	session.tap(0)
	expect_eq(session.state.at(0), CellState.MARK)
	session.tap(0)
	expect_eq(session.state.at(0), CellState.PIECE)
	session.tap(0)
	expect_eq(session.state.at(0), CellState.EMPTY)


func test_tap_places_mode_and_mark_mode() -> void:
	var session := _session()
	session.tap_places = true
	session.tap(0)
	expect_eq(session.state.at(0), CellState.PIECE)
	session.tap_places = false
	session.mark_mode = true
	session.tap(24)
	expect_eq(session.state.at(24), CellState.MARK)


func test_undo_restores_each_step() -> void:
	var session := _session()
	session.tap(0)
	session.tap(0)
	session.undo()
	expect_eq(session.state.at(0), CellState.MARK)
	session.undo()
	expect_eq(session.state.at(0), CellState.EMPTY)
	expect_false(session.can_undo())


func test_a_drag_stroke_is_one_undo_step() -> void:
	var session := _session()
	session.begin_stroke()
	for cell in [0, 1, 2]:
		session.paint(cell, true)
	session.end_stroke()
	expect_eq(session.state.cells_in(CellState.MARK).size(), 3)
	session.undo()
	expect_eq(session.state.cells_in(CellState.MARK).size(), 0)


func test_an_empty_stroke_leaves_no_undo_step() -> void:
	var session := _session()
	session.begin_stroke()
	session.end_stroke()
	expect_false(session.can_undo())


func test_auto_mark_rules_out_around_a_piece() -> void:
	var session := _session()
	session.auto_mark = true
	session.tap_places = true
	session.tap(12)
	for cell in session.puzzle.neighbours(12):
		expect_eq(session.state.at(cell), CellState.MARK)


func test_removing_a_piece_lifts_its_auto_leaves() -> void:
	var session := _session()
	session.auto_mark = true
	session.tap_places = true
	session.tap(12)
	session.tap(12)
	expect_eq(session.state.cells_in(CellState.MARK).size(), 0, "no leaves left behind by a removed piece")


func test_lifting_keeps_hand_laid_leaves_and_other_pieces_leaves() -> void:
	var session := _session()
	session.auto_mark = true
	session.tap_places = true
	session.tap(0)  # rules out row 0, column 0, region a and cell 6
	session.tap(24)  # rules out row 4, column 4, region e and cell 18
	session.mark_mode = true
	session.tap(12)  # a leaf laid by hand
	session.mark_mode = false
	session.tap(0)  # take the first piece away
	expect_eq(session.state.at(12), CellState.MARK, "a hand-laid leaf stays")
	expect_eq(session.state.at(4), CellState.MARK, "row 0 / column 4 cell is still ruled out by the other piece")
	expect_eq(session.state.at(20), CellState.MARK, "row 4 cell is still ruled out by the other piece")
	expect_eq(session.state.at(1), CellState.EMPTY, "only the removed piece ruled this out")
	expect_eq(session.state.at(6), CellState.EMPTY, "the removed piece's neighbour opens again")


func test_undo_after_lifting_brings_leaves_back() -> void:
	var session := _session()
	session.auto_mark = true
	session.tap_places = true
	session.tap(12)
	var with_piece := session.state
	session.tap(12)
	session.undo()
	expect_true(session.state.equals(with_piece), "undo restores the piece and its leaves")
	session.tap(12)
	expect_eq(session.state.cells_in(CellState.MARK).size(), 0, "they still lift after an undo")


func test_a_rule_break_ends_perfect() -> void:
	var session := _session()
	session.tap_places = true
	var seen := []
	session.conflicts_changed.connect(func(cells: PackedInt32Array) -> void: seen.append(cells))
	session.tap(0)
	session.tap(6)
	expect_false(session.perfect)
	expect_eq(seen.back(), cells([0, 6]))


func test_solving_emits_once_and_locks_the_board() -> void:
	var session := _session()
	session.tap_places = true
	var results := []
	session.solved.connect(func(perfect: bool) -> void: results.append(perfect))
	for cell: int in SOLUTION:
		session.tap(cell)
	expect_eq(results, [true])
	session.tap(0)
	expect_eq(session.state.at(0), CellState.EMPTY, "taps no longer change a solved board")
	expect_false(session.can_undo())


func test_hint_apply_ends_perfect() -> void:
	var session := _session()
	var hint := Hint.new(Hint.REVEAL)
	hint.place = PackedInt32Array([1])
	session.apply_hint(hint)
	expect_eq(session.state.at(1), CellState.PIECE)
	expect_false(session.perfect)


func test_bad_cells_are_ignored() -> void:
	var session := _session()
	session.tap(-1)
	session.tap(999)
	var hint := Hint.new(Hint.REVEAL)
	hint.place = PackedInt32Array([-5, 400])
	session.apply_hint(hint)
	expect_eq(session.state.cells_in(CellState.EMPTY).size(), 25)


func test_history_is_bounded() -> void:
	var session := _session()
	for i in PuzzleSession.MAX_HISTORY + 50:
		session.tap(0)
	var undone := 0
	while session.can_undo():
		session.undo()
		undone += 1
	expect_eq(undone, PuzzleSession.MAX_HISTORY)


func _session() -> PuzzleSession:
	var session := PuzzleSession.new(small_puzzle())
	session.auto_mark = false
	return session
