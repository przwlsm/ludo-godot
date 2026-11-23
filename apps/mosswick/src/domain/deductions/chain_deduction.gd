class_name ChainDeduction
extends Deduction
## Tier 4: assume a piece on a cell and follow the easier deductions a few
## steps. If the board breaks, the cell can't hold a piece.

const MAX_STEPS := 24

var _followers: Array[Deduction]


## `followers`: the deductions to follow after the assumption (tiers 1-2).
func _init(followers: Array[Deduction]) -> void:
	_followers = followers


func id() -> String:
	return "chain"


func tier() -> int:
	return EXPERT


func find(state: BoardState) -> DeductionStep:
	for cell in state.puzzle.cell_count():
		if state.is_empty(cell) and _breaks(state.with_cell(cell, CellState.PIECE)):
			var none: Array[PuzzleUnit] = []
			return _step(PackedInt32Array(), PackedInt32Array([cell]), none, PackedInt32Array([cell]))
	return null


func _breaks(state: BoardState) -> bool:
	for i in MAX_STEPS:
		if Rules.is_broken(state):
			return true
		var step: DeductionStep = null
		for deduction in _followers:
			step = deduction.find(state)
			if step != null:
				break
		if step == null:
			return false
		state = step.apply(state)
	return Rules.is_broken(state)
