class_name FerroState
extends RefCounted
## The liquid at one moment: lumps that hold together, each with its spike.

var place := PackedVector2Array()
var speed := PackedVector2Array()
## How tall each spike stands (0..1, past 1 as it quivers) and how fast it grows.
var tall := PackedFloat32Array()
var grow := PackedFloat32Array()
## Which way each spike leans (m at its tip): along the field, away from the magnet.
var lean := PackedVector2Array()
## Pairs near enough to feel each other, looked up now and then.
var pairs := PackedInt32Array()
var pairs_age := 99
## Spikes that stood up during the last step.
var risen := 0


## One round puddle.
static func puddle(spec: FerroSpec, middle := Vector2.ZERO) -> FerroState:
	var state := FerroState.new()
	for i in FerroSpec.COUNT:
		# A sunflower's seeds: even spacing in a round patch.
		var far := spec.apart * 0.54 * sqrt(i + 0.5)
		state.place.append(middle + Vector2.from_angle(i * 2.39996) * far)
		state.speed.append(Vector2.ZERO)
		state.tall.append(0.0)
		state.grow.append(0.0)
		state.lean.append(Vector2.ZERO)
	return state


func copy() -> FerroState:
	var next := FerroState.new()
	next.place = place.duplicate()
	next.speed = speed.duplicate()
	next.tall = tall.duplicate()
	next.grow = grow.duplicate()
	next.lean = lean.duplicate()
	next.pairs = pairs
	next.pairs_age = pairs_age
	return next


func fastest() -> float:
	var most := 0.0
	for one in speed:
		most = maxf(most, one.length_squared())
	return sqrt(most)


func middle() -> Vector2:
	var sum := Vector2.ZERO
	for one in place:
		sum += one
	return sum / place.size()
