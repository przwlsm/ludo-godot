class_name SolveResult
extends RefCounted
## Where the human solver got to, and how.

var state: BoardState
var steps: Array[DeductionStep]


func _init(p_state: BoardState, p_steps: Array[DeductionStep]) -> void:
	state = p_state
	steps = p_steps


func is_solved() -> bool:
	return Rules.is_solved(state)


## The hardest tier used (0 when no step was needed).
func max_tier() -> int:
	var tier := 0
	for step in steps:
		tier = maxi(tier, step.tier)
	return tier
