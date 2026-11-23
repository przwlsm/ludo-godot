class_name Deduction
extends RefCounted
## Base for one named line of reasoning a person uses (spec §3.1). The solver,
## the difficulty grader and the hints all use the same classes. A new
## technique is a new subclass; nothing else changes.

## Spec tiers: 1 Easy, 2 Medium, 3 Hard, 4 Expert.
const EASY := 1
const MEDIUM := 2
const HARD := 3
const EXPERT := 4


## Stable id used by hint texts and the grader.
func id() -> String:
	return ""


func tier() -> int:
	return EASY


## The first move this deduction proves on `state`, or null.
func find(_state: BoardState) -> DeductionStep:
	return null


func _step(place: PackedInt32Array, mark: PackedInt32Array, focus: Array[PuzzleUnit], source := PackedInt32Array()) -> DeductionStep:
	return DeductionStep.new(id(), tier(), place, mark, focus, source)
