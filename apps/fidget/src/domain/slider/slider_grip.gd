class_name SliderGrip
extends RefCounted
## A finger on the upper plate.

## Where on the plate it holds, and where it is and was a step ago (m).
var on_plate := Vector2.ZERO
var at := Vector2.ZERO
var was_at := Vector2.ZERO
## The way it pushes (length 1), or zero for a finger that only rests there. It
## pushes against the plate's ridges: when the plate jumps ahead of it, nothing
## but skin holds that back.
var way := Vector2.ZERO
