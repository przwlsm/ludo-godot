class_name SpinnerState
extends RefCounted
## Where the spinner is and how it moves at one moment. Positive is
## anticlockwise as the player sees it.

## Turned angle on the screen, kept within one turn.
var angle := 0.0
## Spin in the room, not on the screen: turning the phone leaves it alone.
var spin := 0.0
## Spin the player sees (and the bearing feels).
var seen_spin := 0.0
## Tilt of the disc away from flat (rad), and how fast it changes.
var wobble := Vector2.ZERO
var wobble_speed := Vector2.ZERO
## A finger is gripping an arm or the cap.
var held := false


func copy() -> SpinnerState:
	var next := SpinnerState.new()
	next.angle = angle
	next.spin = spin
	next.seen_spin = seen_spin
	next.wobble = wobble
	next.wobble_speed = wobble_speed
	next.held = held
	return next
