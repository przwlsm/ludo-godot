class_name LockState
extends RefCounted
## The lock at one moment.

enum Event { MARK, TAKES, GATE, OPENED, SHUT, HELD }

## How far the dial and the two wheels behind it have turned (rad). The third
## wheel sits on the dial's own spindle.
var dial := 0.0
var speed := 0.0
var second := 0.0
var first := 0.0
## The shackle: how far it is out (m), how fast, and whether the bolt lets it go.
var out := 0.0
var out_speed := 0.0
var open := false
## The three numbers that open it.
var code := PackedInt32Array([0, 0, 0])
## How many of its numbers are right so far, 0..3.
var right := 0
## What happened in the last step: [Event, how hard].
var events: Array[Array] = []


func copy() -> LockState:
	var next := LockState.new()
	next.dial = dial
	next.speed = speed
	next.second = second
	next.first = first
	next.out = out
	next.out_speed = out_speed
	next.open = open
	next.code = code
	next.right = right
	return next


## The number under the pointer, with its fraction.
func number() -> float:
	return fposmod(dial / LockSpec.MARK, LockSpec.MARKS)
