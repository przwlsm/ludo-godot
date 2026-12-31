class_name CradleState
extends RefCounted
## The five balls at one moment, left to right.

## String angles (rad), right is positive, and how fast they change.
var angle := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0])
var speed := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0])
## The hardest click during the last step (m/s, 0 for none) and between which
## balls: 0 the two on the left, 3 the two on the right.
var click := 0.0
var click_at := 0
## The widest gap between each pair since they last touched (rad).
var gap := PackedFloat64Array([0.0, 0.0, 0.0, 0.0])


func copy() -> CradleState:
	var next := CradleState.new()
	next.angle = angle.duplicate()
	next.speed = speed.duplicate()
	next.gap = gap.duplicate()
	return next


## The fastest ball (rad/s).
func liveliest() -> float:
	var most := 0.0
	for v in speed:
		most = maxf(most, absf(v))
	return most
