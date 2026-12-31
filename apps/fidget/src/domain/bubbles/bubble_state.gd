class_name BubbleState
extends RefCounted
## The sheet at one moment.

## How far each dome's top is pushed in (m): 0 is up, twice its height is down.
var depth := PackedFloat64Array()
var speed := PackedFloat64Array()
## 1 for a bubble that last arrived at its down side.
var side := PackedByteArray()
## How deep a fingertip would be there if nothing stopped it (m), from the front
## and from behind.
var front := PackedFloat64Array()
var back := PackedFloat64Array()
## Bubbles that came to their other side during the last step: [bubble, how fast
## (m/s, positive for down)].
var snapped: Array = []
## The sheet turned about its upright middle line (rad), and how fast.
var turn := 0.0
var turn_speed := 0.0


func _init() -> void:
	for list: String in ["depth", "speed", "front", "back"]:
		var zeros := PackedFloat64Array()
		zeros.resize(BubbleSpec.COUNT)
		set(list, zeros)
	side.resize(BubbleSpec.COUNT)


func copy() -> BubbleState:
	var next := BubbleState.new()
	next.depth = depth.duplicate()
	next.speed = speed.duplicate()
	next.side = side.duplicate()
	next.front = front.duplicate()
	next.back = back.duplicate()
	next.turn = turn
	next.turn_speed = turn_speed
	return next


## Down for good, not only dented.
func is_down(i: int) -> bool:
	return side[i] == 1


func count_down() -> int:
	var count := 0
	for i in BubbleSpec.COUNT:
		count += side[i]
	return count


## The sheet seen from its other side: what was down is up, and mirrored.
func turned_over(spec: BubbleSpec) -> BubbleState:
	var next := copy()
	for i in BubbleSpec.COUNT:
		var from := BubbleSpec.behind(i)
		next.depth[i] = 2.0 * spec.high - depth[from]
		next.speed[i] = -speed[from]
		next.side[i] = 1 - side[from]
		next.front[i] = back[from]
		next.back[i] = front[from]
	return next
