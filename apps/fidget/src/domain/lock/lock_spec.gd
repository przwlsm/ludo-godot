class_name LockSpec
extends RefCounted
## The numbers that make one combination lock what it is. SI units, angles in
## rad, turning left (against the clock) counted as more. Read from
## data/toys/lock.json, every value range-checked.

const MATERIALS := ["steel", "brass", "ocean", "coral"]
const MARKS := 40
const MARK := TAU / MARKS

## Places, from the middle of the dial (m).
const BODY := 0.024
const DIAL := 0.0185
const LEG := 0.014  # each leg of the shackle, left and right
const SHACKLE_TOP := 0.050

## How far a wheel lets the next one turn before it takes it along: nearly round.
var slack := TAU - 0.5
## A number may be missed by this many marks.
var forgives := 1.25
## The dial slows down by itself: steadily (rad/s2), and by its speed (1/s).
var friction := 26.0
var drag := 1.6
## The shackle (m, m/s2): how far it comes out, its spring, and how far it gives
## while locked.
var travel := 0.009
var spring := 30.0
var gives := 0.0007


static func from_dict(data: Dictionary) -> LockSpec:
	var spec := LockSpec.new()
	var dial := _part(data, "dial")
	spec.forgives = SafeRead.float_in(dial, "forgives", spec.forgives, 0.3, 3.0)
	spec.friction = SafeRead.float_in(dial, "friction", spec.friction, 1.0, 1000.0)
	spec.drag = SafeRead.float_in(dial, "drag", spec.drag, 0.0, 50.0)
	var shackle := _part(data, "shackle")
	spec.travel = SafeRead.float_in(shackle, "travel", spec.travel, 0.003, 0.02)
	spec.spring = SafeRead.float_in(shackle, "spring", spec.spring, 1.0, 500.0)
	return spec


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
