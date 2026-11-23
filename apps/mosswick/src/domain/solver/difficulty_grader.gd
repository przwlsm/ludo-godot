class_name DifficultyGrader
extends RefCounted
## Band = the hardest tier the human solver needed; score = weighted step count
## (spec §3.4). A puzzle the solver can't finish needs guessing and is rejected.

const WEIGHTS := {1: 1, 2: 3, 3: 8, 4: 20}

var _solver: HumanSolver


func _init(solver: HumanSolver) -> void:
	_solver = solver


## The puzzle with its grade, or null when logic alone can't solve it.
func grade(puzzle: Puzzle) -> Puzzle:
	var result := _solver.solve(BoardState.new(puzzle))
	if not result.is_solved():
		return null
	var score := 0
	for step in result.steps:
		score += WEIGHTS.get(step.tier, 0)
	return puzzle.with_solution(result.state.pieces()).with_grade(maxi(1, result.max_tier()), score)
