class_name SlimeState
extends RefCounted
## The slime at one moment.

enum Event { TOUCH, SLIP, LEFT, BURST }


## A finger in the slime, or the place one has just left.
class Grab:
	var id := 0
	var held := true
	var at := Vector2.ZERO
	var pull := Vector2.ZERO  # what it stretched and the slime has not yet forgotten (m)
	var speed := Vector2.ZERO  # how fast the slime moves with it (m/s)
	var press := 0.0  # how deep the springy part of its dent is, 1 is full
	var press_speed := 0.0
	var set_in := 0.0  # the part of the dent that has flowed, and stays
	var trail := Vector2.ZERO  # where it last left a dent behind

	func copy() -> Grab:
		var next := Grab.new()
		next.id = id
		next.held = held
		next.at = at
		next.pull = pull
		next.speed = speed
		next.press = press
		next.press_speed = press_speed
		next.set_in = set_in
		next.trail = trail
		return next


## Where each piece of the slab is now (m).
var place := PackedVector2Array()
var grabs: Array[Grab] = []
## Dents left behind: x, y (m), how deep (1 is a finger's), how wide (of a finger's).
var dents := PackedVector4Array()
## Bubbles under the skin: x, y, radius (m), how far they have risen 0..1.
var bubbles := PackedVector4Array()
## What happened in the last step: [Event, where, how much].
var events: Array[Array] = []
## The row of the net looked after last.
var row := 0


static func slab(spec: SlimeSpec) -> SlimeState:
	var state := SlimeState.new()
	state.place.resize(SlimeSpec.COUNT)
	for i in SlimeSpec.COUNT:
		state.place[i] = spec.home(i)
	return state


func copy() -> SlimeState:
	var next := SlimeState.new()
	next.place = place.duplicate()
	for grab in grabs:
		next.grabs.append(grab.copy())
	next.dents = dents.duplicate()
	next.bubbles = bubbles.duplicate()
	next.row = row
	return next
