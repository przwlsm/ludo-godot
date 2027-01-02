class_name WaterSpec
extends RefCounted
## A dish of water with candles floating on it. SI units. Read from
## data/toys/water.json, every value range-checked. Sources: docs/water-plan.md.

const MATERIALS := ["ivory", "lotus", "sea", "violet", "moonlight"]
const MOST_CANDLES := 7
const MOST_RINGS := 12
const GRAVITY := 9.81
const TENSION := 0.0728  # N/m
const DENSITY := 998.0
const RING_LASTS := 1.55  # s
const RING_SPEED := 0.24  # m/s of the tallest crest
const CLINGS := 0.0027  # m: the pull of two candles falls to a third in this

var half := Vector2(0.064, 0.106)
var corner := 0.048
var count := 6
var wide := 0.019  # half a candle
var weight := 0.020
var bob := 3.4  # Hz
var bob_drag := 3.0  # 1/s
var drift := 0.22  # 1/s it loses its way on the water
var slosh := 2.4  # Hz
var slosh_fades := 2.6  # s to a third
var slosh_most := 0.07  # rad
var slosh_follows := 0.8
var dent := 0.9
var drag := 0.7
var every := 0.011  # m between two rings of a dragged finger
var stream := 5.0  # 1/s a moving finger takes the water with it


static func from_dict(data: Dictionary, _material: String) -> WaterSpec:
	var spec := WaterSpec.new()
	var candles := _part(data, "candles")
	spec.count = int(SafeRead.float_in(candles, "count", spec.count, 1.0, MOST_CANDLES))
	spec.wide = SafeRead.float_in(candles, "wide", spec.wide * 2.0, 0.015, 0.045) * 0.5
	spec.weight = SafeRead.float_in(candles, "weight", spec.weight, 0.001, 0.2)
	spec.bob = SafeRead.float_in(candles, "bob", spec.bob, 0.5, 8.0)
	spec.bob_drag = SafeRead.float_in(candles, "bobDrag", spec.bob_drag, 0.2, 12.0)
	spec.drift = SafeRead.float_in(candles, "drift", spec.drift, 0.02, 5.0)
	var moves := _part(data, "slosh")
	spec.slosh = SafeRead.float_in(moves, "hertz", spec.slosh, 0.5, 6.0)
	spec.slosh_fades = SafeRead.float_in(moves, "fades", spec.slosh_fades, 0.3, 20.0)
	spec.slosh_most = SafeRead.float_in(moves, "most", spec.slosh_most, 0.02, 0.3)
	spec.slosh_follows = SafeRead.float_in(moves, "follows", spec.slosh_follows, 0.0, 2.0)
	var touch := _part(data, "touch")
	spec.dent = SafeRead.float_in(touch, "dent", spec.dent, 0.0, 2.0)
	spec.drag = SafeRead.float_in(touch, "drag", spec.drag, 0.0, 2.0)
	spec.every = SafeRead.float_in(touch, "every", spec.every, 0.004, 0.05)
	spec.stream = SafeRead.float_in(touch, "stream", spec.stream, 0.0, 30.0)
	return spec


## How fast crests of this length run (m/s): gravity pulls long ones flat, the
## water's skin the short ones, so none is slower than 23 cm a second.
static func crest_speed(length: float) -> float:
	var k := TAU / maxf(length, 0.0001)
	return sqrt(GRAVITY / k + TENSION * k / DENSITY)


## How far inside the dish's wall this is (m), below 0 outside, and which way the wall is.
func room(at: Vector2) -> float:
	var past := at.abs() - half + Vector2.ONE * corner
	return corner - past.max(Vector2.ZERO).length() - minf(maxf(past.x, past.y), 0.0)


func to_wall(at: Vector2) -> Vector2:
	var past := at.abs() - half + Vector2.ONE * corner
	var way := past.normalized() if past.x > 0.0 and past.y > 0.0 else (Vector2.RIGHT if past.x > past.y else Vector2.DOWN)
	return Vector2(way.x * signf(at.x), way.y * signf(at.y))


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
