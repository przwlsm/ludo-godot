class_name DeductionHint
extends HintStrategy
## The next move the human solver can prove, with its reasoning (spec §4).

var _solver: HumanSolver


func _init(solver: HumanSolver) -> void:
	_solver = solver


func find(state: BoardState) -> Hint:
	var step := _solver.next_step(state)
	return Hint.from_step(step) if step != null else null
