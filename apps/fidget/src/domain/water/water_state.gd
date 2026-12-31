class_name WaterState
extends RefCounted
## The dish at one moment. x right, y away from the player.

enum Event { TOUCH, LEFT, STIR, CANDLES, WALL, LAP }


class Candle:
	var at := Vector2.ZERO
	var speed := Vector2.ZERO
	var high := 0.0  # above how it floats at rest (m)
	var rise := 0.0
	var lean := Vector2.ZERO  # rad
	var lean_speed := Vector2.ZERO
	var held := -1  # by this finger
	var flame := Vector2.ZERO  # how the air bends it, 0..1
	var shiver := 0.0

	func copy() -> Candle:
		var next := Candle.new()
		next.at = at
		next.speed = speed
		next.high = high
		next.rise = rise
		next.lean = lean
		next.lean_speed = lean_speed
		next.held = held
		next.flame = flame
		next.shiver = shiver
		return next


var candles: Array[Candle] = []
## Rings on their way out: x, y (m), age (s), strength (the dent, mm).
var rings := PackedVector4Array()
## How far the whole water leans, and how fast.
var slosh := Vector2.ZERO
var slosh_speed := Vector2.ZERO
var fingers := {}  # touch id -> [where, where its last ring began]
## What happened in the last step: [Event, where, how much].
var events: Array[Array] = []


static func calm(spec: WaterSpec) -> WaterState:
	const PLACES: Array[Vector2] = [Vector2(-0.45, 0.55), Vector2(0.42, 0.68), Vector2(0.10, 0.12), Vector2(-0.50, -0.18), Vector2(0.52, -0.32), Vector2(-0.12, -0.66), Vector2(0.0, 0.85)]
	var state := WaterState.new()
	for i in spec.count:
		var candle := Candle.new()
		candle.at = PLACES[i] * (spec.half - Vector2.ONE * spec.wide * 0.6)
		state.candles.append(candle)
	return state


func copy() -> WaterState:
	var next := WaterState.new()
	for candle in candles:
		next.candles.append(candle.copy())
	next.rings = rings.duplicate()
	next.slosh = slosh
	next.slosh_speed = slosh_speed
	next.fingers = fingers.duplicate(true)
	return next


## Nothing the eye could see moves.
func is_calm() -> bool:
	if not rings.is_empty() or slosh.length() > 0.001 or slosh_speed.length() > 0.02:
		return false
	return candles.all(func(c: Candle) -> bool: return c.speed.length() < 0.0015 and absf(c.rise) < 0.001 and c.held < 0)
