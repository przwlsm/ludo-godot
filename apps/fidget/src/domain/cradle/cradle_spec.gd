class_name CradleSpec
extends RefCounted
## The numbers that make one Newton's cradle what it is. SI units. Read from
## data/toys/cradle.json, every value range-checked.

const BALLS := 5
const MATERIALS := ["steel", "brass", "ceramic", "stone"]

## Size of a ball, and from where a string hangs to the ball's middle (m).
var radius := 0.013
var string := 0.085
## The toy is a desk cradle drawn smaller, to fit the phone. It keeps the big
## one's time: it swings as one with strings this long (m).
var real_string := 0.15
## Where the strings hang, above the middle of the toy (m).
var top := 0.058
## Farthest swing (rad): the strings meet the frame.
var farthest := 0.63

## Share of the closing speed two balls keep when they click.
var bounce := 0.991
## A slower touch than this (m/s) doesn't bounce at all.
var dead_below := 0.004
## Two balls click only if they had been this far apart (rad): balls that rest
## against each other are silent.
var apart := 0.012
## Swing lost to air and strings each second, and with a hand above it.
var air := 0.02
var hand_air := 1.6

## Friction where the strings meet the frame (rad/s2). It is the same however
## slow the swing, so it is what finally brings the balls to a stop.
var rub := 0.012

## How quickly a held ball follows the finger (1/s), and at most (rad/s).
var follow := 32.0
var top_speed := 14.0
## A finger may miss a ball by this many ball sizes and still take it.
var grab := 2.1
## How far the pull of gravity follows the phone's tilt, from its feet (rad).
var tilt_most := 0.75


static func from_dict(data: Dictionary, material: String) -> CradleSpec:
	var spec := CradleSpec.new()
	var shape := _part(data, "shape")
	spec.radius = SafeRead.float_in(shape, "radius", spec.radius, 0.004, 0.05)
	spec.string = SafeRead.float_in(shape, "string", spec.string, 0.03, 0.5)
	spec.real_string = SafeRead.float_in(shape, "realString", spec.real_string, 0.03, 1.0)
	spec.top = SafeRead.float_in(shape, "top", spec.top, 0.0, 0.3)
	spec.farthest = SafeRead.float_in(shape, "farthest", spec.farthest, 0.1, 1.2)
	var made_of := _part(_part(data, "materials"), material if MATERIALS.has(material) else MATERIALS[0])
	spec.bounce = SafeRead.float_in(made_of, "bounce", spec.bounce, 0.0, 1.0)
	var swing := _part(data, "swing")
	spec.dead_below = SafeRead.float_in(swing, "deadBelow", spec.dead_below, 0.0, 0.1)
	spec.apart = SafeRead.float_in(swing, "apart", spec.apart, 0.0, 0.2)
	spec.air = SafeRead.float_in(swing, "air", spec.air, 0.0, 5.0)
	spec.rub = SafeRead.float_in(swing, "rub", spec.rub, 0.0, 2.0)
	spec.hand_air = SafeRead.float_in(swing, "handAir", spec.hand_air, 0.0, 20.0)
	spec.tilt_most = SafeRead.float_in(swing, "tiltMost", spec.tilt_most, 0.0, 1.2)
	var touch := _part(data, "touch")
	spec.follow = SafeRead.float_in(touch, "follow", spec.follow, 5.0, 200.0)
	spec.top_speed = SafeRead.float_in(touch, "topSpeed", spec.top_speed, 1.0, 40.0)
	spec.grab = SafeRead.float_in(touch, "grab", spec.grab, 1.0, 5.0)
	return spec


## Where ball `i`'s string hangs, from the middle of the toy.
func hook(i: int) -> Vector2:
	return Vector2((i - (BALLS - 1) * 0.5) * 2.0 * radius, top)


## Where ball `i` is when its string is turned by `angle` (right is positive).
func ball_at(i: int, angle: float) -> Vector2:
	return hook(i) + Vector2(sin(angle), -cos(angle)) * string


## The string angle that puts ball `i` under a finger.
func angle_to(i: int, finger: Vector2) -> float:
	var from := finger - hook(i)
	return clampf(atan2(from.x, -from.y), -farthest, farthest)


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
