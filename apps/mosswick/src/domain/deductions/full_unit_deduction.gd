class_name FullUnitDeduction
extends Deduction
## Tier 1: a row, column or region that already has K pieces can't take more.


func id() -> String:
	return "full_unit"


func tier() -> int:
	return EASY


func find(state: BoardState) -> DeductionStep:
	for unit in state.puzzle.units():
		var open := state.empties(unit)
		if state.need(unit) == 0 and not open.is_empty():
			var focus: Array[PuzzleUnit] = [unit]
			return _step(PackedInt32Array(), open, focus)
	return null
