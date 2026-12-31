class_name GyroballState
extends RefCounted
## The ball at one moment.

var spin := 0.0  # rad/s of the wheel
var wheel_angle := 0.0
var ring_angle := 0.0  # where in its groove the wheel's axle points
var ring_speed := 0.0
var driven := false  # the wrist is ahead of the wheel now


func copy() -> GyroballState:
	var next := GyroballState.new()
	next.spin = spin
	next.wheel_angle = wheel_angle
	next.ring_angle = ring_angle
	next.ring_speed = ring_speed
	next.driven = driven
	return next
