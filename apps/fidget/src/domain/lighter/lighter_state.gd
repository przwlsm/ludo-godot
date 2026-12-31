class_name LighterState
extends RefCounted
## The lighter at one moment.

enum Event { SLIP, OPENED, SHUT, SPARK, TOOTH, LIT, OUT }

## The lid (rad, 0 is shut) and the wheel (rad, minus is the way a thumb rolls it).
var angle := 0.0
var speed := 0.0
var wheel := 0.0
var wheel_speed := 0.0
## How far the wheel has turned fast enough to spark in this stroke (rad).
var struck := 0.0
var lit := false
var flame := 0.0  # 0..1, how tall it stands
## What happened in the last step: [Event, how hard].
var events: Array[Array] = []


func copy() -> LighterState:
	var next := LighterState.new()
	next.angle = angle
	next.speed = speed
	next.wheel = wheel
	next.wheel_speed = wheel_speed
	next.struck = struck
	next.lit = lit
	next.flame = flame
	return next


func is_open(spec: LighterSpec) -> bool:
	return angle > spec.slips
