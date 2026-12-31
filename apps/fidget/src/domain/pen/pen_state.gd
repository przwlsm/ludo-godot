class_name PenState
extends RefCounted
## The pen at one moment.

## TOOTH: the cam slipped over its tooth. BOTTOM: the button is all the way in.
## REST: the spring brought it back to where it stays.
enum Event { TOOTH, BOTTOM, REST }

## How far the button is in (m) and how fast (m/s).
var down := 0.0
var speed := 0.0
## Its next resting place: out to write, or in.
var writing := false
## How far the cam has turned (eighths of a turn; it goes on for ever).
var cam := 0.0
## How far a fingertip has come down (m), 0 when it is away.
var finger := 0.0
## What happened during the last step: [Event, how hard (m/s)].
var events: Array = []


func copy() -> PenState:
	var next := PenState.new()
	next.down = down
	next.speed = speed
	next.writing = writing
	next.cam = cam
	next.finger = finger
	return next
