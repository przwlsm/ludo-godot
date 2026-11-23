class_name Rules
## Rule breaks and completion (spec §2). A board with K pieces in every unit and
## no rule break is the solution, because every shipped puzzle is unique.


## Piece cells that break a rule: too many in a row, column or region, or touching.
static func conflicts(state: BoardState) -> PackedInt32Array:
	var bad := {}
	var puzzle := state.puzzle
	for unit in puzzle.units():
		if state.count(unit, CellState.PIECE) > puzzle.k:
			for cell in unit.cells:
				if state.is_piece(cell):
					bad[cell] = true
	for cell in state.pieces():
		for other in puzzle.neighbours(cell):
			if state.is_piece(other):
				bad[cell] = true
				bad[other] = true
	var found := PackedInt32Array(bad.keys())
	found.sort()
	return found


static func is_solved(state: BoardState) -> bool:
	for unit in state.puzzle.units():
		if state.count(unit, CellState.PIECE) != state.puzzle.k:
			return false
	return conflicts(state).is_empty()


## True when the board can no longer be finished: a rule break, or a unit that
## has too few open cells left for the pieces it still needs. Used by the solver.
static func is_broken(state: BoardState) -> bool:
	if not conflicts(state).is_empty():
		return true
	for unit in state.puzzle.units():
		if state.empties(unit).size() < state.need(unit):
			return true
	return false


## Player mistakes against the known solution: pieces that are not in it, and
## leaves on cells that are.
static func mistakes(state: BoardState) -> PackedInt32Array:
	var found := PackedInt32Array()
	if not state.puzzle.has_solution():
		return found
	for cell in state.cells.size():
		var in_solution := state.puzzle.is_solution_cell(cell)
		if (state.is_piece(cell) and not in_solution) or (state.at(cell) == CellState.MARK and in_solution):
			found.append(cell)
	return found


## True when a piece on the board already rules `cell` out: it touches a
## piece, or one of its units is already full. Auto-mark uses it to lift the
## leaves a removed piece laid.
static func is_ruled_out(state: BoardState, cell: int) -> bool:
	var puzzle := state.puzzle
	for other in puzzle.neighbours(cell):
		if state.is_piece(other):
			return true
	for unit: PuzzleUnit in puzzle.units_of(cell):
		if state.count(unit, CellState.PIECE) >= puzzle.k:
			return true
	return false


## The cells that placing a piece on `cell` rules out: its neighbours, plus the
## rest of any unit it fills. Used by auto-mark (spec §2).
static func ruled_out_by(state: BoardState, cell: int) -> PackedInt32Array:
	var next := state.with_cell(cell, CellState.PIECE)
	var out := {}
	for other in state.puzzle.neighbours(cell):
		if next.is_empty(other):
			out[other] = true
	for unit: PuzzleUnit in state.puzzle.units_of(cell):
		if next.need(unit) <= 0:
			for other in next.empties(unit):
				out[other] = true
	return PackedInt32Array(out.keys())
