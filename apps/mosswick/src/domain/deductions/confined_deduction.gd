class_name ConfinedDeduction
extends Deduction
## Tier 2, both directions of one idea:
##  - "Region in one line": a region whose open cells all sit in one row (or
##    column) must fill that line's quota there, so the rest of the line is out.
##  - "Line in one region": a row (or column) whose open cells all sit in one
##    region fills that region's quota, so the rest of the region is out.


func id() -> String:
	return "confined"


func tier() -> int:
	return MEDIUM


func find(state: BoardState) -> DeductionStep:
	var puzzle := state.puzzle
	for region in puzzle.region_units():
		for lines in [puzzle.rows(), puzzle.columns()]:
			var step := _confined_in(state, region, lines)
			if step != null:
				return step
	for lines in [puzzle.rows(), puzzle.columns()]:
		for line: PuzzleUnit in lines:
			var step := _confined_in(state, line, puzzle.region_units())
			if step != null:
				return step
	return null


## If all of `inner`'s open cells lie in one unit of `outers` and `inner` needs
## at least what that unit needs, the outer unit's other open cells are out.
func _confined_in(state: BoardState, inner: PuzzleUnit, outers: Array) -> DeductionStep:
	var open := state.empties(inner)
	var need := state.need(inner)
	if open.is_empty() or need <= 0:
		return null
	for outer: PuzzleUnit in outers:
		if not _all_in(open, outer):
			continue
		if need < state.need(outer):
			return null
		var out := PackedInt32Array()
		for cell in state.empties(outer):
			if not inner.has(cell):
				out.append(cell)
		if out.is_empty():
			return null
		var focus: Array[PuzzleUnit] = [inner, outer]
		return _step(PackedInt32Array(), out, focus)
	return null


func _all_in(cells: PackedInt32Array, unit: PuzzleUnit) -> bool:
	for cell in cells:
		if not unit.has(cell):
			return false
	return true
