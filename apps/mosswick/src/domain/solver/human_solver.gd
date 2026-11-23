class_name HumanSolver
extends RefCounted
## Solves like a person: applies the easiest deduction that makes progress,
## again and again (spec §3.1). Grades difficulty and powers hints.

var _deductions: Array[Deduction]


## Deductions in the order to try them (easiest first).
func _init(deductions: Array[Deduction]) -> void:
	_deductions = deductions


## Every technique in the spec, easiest first.
static func standard() -> HumanSolver:
	var easy_and_medium: Array[Deduction] = [
		NeighboursDeduction.new(), FullUnitDeduction.new(), LastSpaceDeduction.new(),
		ConfinedDeduction.new(), WouldEmptyDeduction.new(),
	]
	var all: Array[Deduction] = easy_and_medium.duplicate()
	all.append(PigeonholeDeduction.new())
	all.append(ChainDeduction.new(easy_and_medium))
	return HumanSolver.new(all)


## The next move a person could prove, using techniques up to `max_tier`.
func next_step(state: BoardState, max_tier := Deduction.EXPERT) -> DeductionStep:
	for deduction in _deductions:
		if deduction.tier() <= max_tier:
			var step := deduction.find(state)
			if step != null:
				return step
	return null


## Applies steps until solved or stuck. Each step changes at least one cell, so
## the loop ends within cell_count steps.
func solve(state: BoardState, max_tier := Deduction.EXPERT) -> SolveResult:
	var steps: Array[DeductionStep] = []
	for i in state.puzzle.cell_count() + 1:
		if Rules.is_broken(state) or Rules.is_solved(state):
			break
		var step := next_step(state, max_tier)
		if step == null:
			break
		steps.append(step)
		state = step.apply(state)
	return SolveResult.new(state, steps)
