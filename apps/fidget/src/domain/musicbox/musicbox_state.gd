class_name MusicboxState
extends RefCounted
## The clockwork at one moment.

## Turns of the cylinder left in the spring.
var wound := 0.0
## How far round the cylinder is (0..1), and its speed (turns a second).
var place := 0.995
var speed := 0.0
var key := 0.0  # rad, clockwise
## In the last step: teeth let go as (tooth, when: 0 at its start, 1 at its end),
## clicks of the key, and whether the spring is full.
var plucked := PackedVector2Array()
var clicks := 0
var full := false


func copy() -> MusicboxState:
	var next := MusicboxState.new()
	next.wound = wound
	next.place = place
	next.speed = speed
	next.key = key
	return next
