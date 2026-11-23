class_name WouldEmptyDeduction
extends Deduction
## Tier 2: a cell can't hold a piece if that piece would leave some row, column
## or region with too few open cells for the pieces it still needs.


func id() -> String:
	return "would_empty"


func tier() -> int:
	return MEDIUM


func find(state: BoardState) -> DeductionStep:
	var puzzle := state.puzzle
	for cell in puzzle.cell_count():
		if not state.is_empty(cell):
			continue
		var blocked := {}
		var touched := {}  # only units that lose open cells can starve
		for unit: PuzzleUnit in puzzle.units_of(cell):
			touched[unit] = true
		for out in Rules.ruled_out_by(state, cell):
			blocked[out] = true
			for unit: PuzzleUnit in puzzle.units_of(out):
				touched[unit] = true
		for unit: PuzzleUnit in touched:
			if _starves(state, unit, cell, blocked):
				var focus: Array[PuzzleUnit] = [unit]
				return _step(PackedInt32Array(), PackedInt32Array([cell]), focus, PackedInt32Array([cell]))
	return null


func _starves(state: BoardState, unit: PuzzleUnit, cell: int, blocked: Dictionary) -> bool:
	var need := state.need(unit)
	var open := 0
	for other in unit.cells:
		if other == cell:
			need -= 1
		elif state.is_empty(other) and not blocked.has(other):
			open += 1
	return open < need
