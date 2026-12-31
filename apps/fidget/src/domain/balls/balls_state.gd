class_name BallsState
extends RefCounted
## The balls at one moment.

enum Hit { BALL, RIM }

var place := PackedVector2Array()
var speed := PackedVector2Array()
## How each ball has turned by rolling.
var turn: Array[Quaternion] = []
## Knocks during the last step: [Hit, how hard (m/s), where].
var hits: Array = []


## Lying apart, in two loose rows.
static func scattered(spec: BallsSpec) -> BallsState:
	var state := BallsState.new()
	for i in BallsSpec.COUNT:
		var row := i / 4
		state.place.append(Vector2((i % 4 - 1.5) * spec.radius * 2.35 + row * 0.002, (0.5 - row) * spec.radius * 3.4 + 0.0013 * (i % 3)))
		state.speed.append(Vector2.ZERO)
		state.turn.append(Quaternion(Vector3(0.3, 0.8, 0.52).normalized(), i * 1.7))
	return state


func copy() -> BallsState:
	var next := BallsState.new()
	next.place = place.duplicate()
	next.speed = speed.duplicate()
	next.turn = turn.duplicate()
	return next


func fastest() -> float:
	var most := 0.0
	for one in speed:
		most = maxf(most, one.length())
	return most
