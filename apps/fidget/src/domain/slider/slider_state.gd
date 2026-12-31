class_name SliderState
extends RefCounted
## The upper plate at one moment.

enum Event { SEAT, RIDGE }

## Its middle, from the middle of the lower plate (m), and how fast (m/s).
var place := Vector2.ZERO
var speed := Vector2.ZERO
## Twisted (rad), and how fast.
var angle := 0.0
var spin := 0.0
## What the last step passed: [Event, how fast (m/s)]. SEAT: the magnets came
## face to face. RIDGE: they let go of one place for the next.
var passed: Array = []


func copy() -> SliderState:
	var next := SliderState.new()
	next.place = place
	next.speed = speed
	next.angle = angle
	next.spin = spin
	return next


## Where a point of the plate is now.
func to_world(on_plate: Vector2) -> Vector2:
	return place + on_plate.rotated(angle)


func to_plate(at: Vector2) -> Vector2:
	return (at - place).rotated(-angle)
