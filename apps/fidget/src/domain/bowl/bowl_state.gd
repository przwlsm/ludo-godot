class_name BowlState
extends RefCounted
## The bowl at one moment.

## How strongly each note's two shapes swing: [note 0 one way, note 0 the other,
## note 1 one way, ...]. A full strike makes the loudest 1.
var level := PackedFloat32Array()
## How long the mallet has been bouncing (s), and the knocks it made this step.
var bounce := 0.0
var knocks := 0


func _init() -> void:
	level.resize(BowlSpec.NOTES * 2)


func copy() -> BowlState:
	var next := BowlState.new()
	next.level = level.duplicate()
	next.bounce = bounce
	return next


## How strongly one note sounds, whichever way it swings.
func strength(note: int) -> float:
	return Vector2(level[note * 2], level[note * 2 + 1]).length()


## Which way the lowest note's ellipse points (rad).
func points() -> float:
	return Vector2(level[0], level[1]).angle() * 0.5


func is_still() -> bool:
	for one in level:
		if absf(one) > 0.0005:
			return false
	return true
