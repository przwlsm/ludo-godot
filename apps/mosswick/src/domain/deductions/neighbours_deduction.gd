class_name NeighboursDeduction
extends Deduction
## Tier 1: cells touching a piece can't hold a piece.


func id() -> String:
	return "neighbours"


func tier() -> int:
	return EASY


func find(state: BoardState) -> DeductionStep:
	for cell in state.pieces():
		var open := PackedInt32Array()
		for other in state.puzzle.neighbours(cell):
			if state.is_empty(other):
				open.append(other)
		if not open.is_empty():
			var none: Array[PuzzleUnit] = []
			return _step(PackedInt32Array(), open, none, PackedInt32Array([cell]))
	return null
