class_name Hint
extends RefCounted
## What a hint shows (spec §4): the units to nudge towards, the reasoning id
## for the explanation, and the cells "Show me" changes.

const MISTAKE := "mistake"
const DEDUCTION := "deduction"
const REVEAL := "reveal"

var kind: String
## The deduction id when kind is DEDUCTION ("last_space", "confined", ...).
var reason: String
var tier: int
var focus: Array[PuzzleUnit]
var source: PackedInt32Array
var place: PackedInt32Array
var mark: PackedInt32Array
var remove: PackedInt32Array


func _init(p_kind: String, p_reason := "", p_tier := 0) -> void:
	kind = p_kind
	reason = p_reason
	tier = p_tier
	focus = []


static func from_step(step: DeductionStep) -> Hint:
	var hint := Hint.new(DEDUCTION, step.deduction_id, step.tier)
	hint.focus = step.focus
	hint.source = step.source
	hint.place = step.place
	hint.mark = step.mark
	return hint


## Every cell the hint points at: its targets, causes and wrong cells.
func cells() -> PackedInt32Array:
	var all := place.duplicate()
	all.append_array(mark)
	all.append_array(remove)
	all.append_array(source)
	return all
