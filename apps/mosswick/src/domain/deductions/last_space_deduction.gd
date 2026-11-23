class_name LastSpaceDeduction
extends Deduction
## Tier 1: a unit with exactly as many open cells as pieces still needed gets a
## piece in each of them.


func id() -> String:
	return "last_space"


func tier() -> int:
	return EASY


func find(state: BoardState) -> DeductionStep:
	# Regions first: "the only space left in this patch" reads best as a hint.
	var ordered := state.puzzle.region_units() + state.puzzle.rows() + state.puzzle.columns()
	for unit: PuzzleUnit in ordered:
		var open := state.empties(unit)
		var need := state.need(unit)
		if need > 0 and open.size() == need:
			var focus: Array[PuzzleUnit] = [unit]
			return _step(open, PackedInt32Array(), focus)
	return null
