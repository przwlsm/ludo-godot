class_name BallsSpec
extends RefCounted
## The numbers that make one tray of balls what it is. SI units. Read from
## data/toys/balls.json, every value range-checked.

const COUNT := 8
const MATERIALS := ["steel", "brass", "glass", "jade"]
## A rolling ball also has to be set turning, so it gains speed at 5/7 of what a
## sliding one would.
const ROLLING := 5.0 / 7.0

## Half the floor of the tray, and the size of a ball (m).
var half := Vector2(0.028, 0.047)
var radius := 0.0055
## Share of the closing speed kept: ball on ball, ball on the wooden rim.
var bounce := 0.92
var rim_bounce := 0.5
## Closing slower than this (m/s) doesn't bounce.
var dead_below := 0.015
## Rolling resistance: a slope less than this holds a ball still.
var resistance := 0.006
## Speed lost to air and cloth each second.
var drag := 0.12
## How quickly a held ball follows the finger (1/s), and at most (m/s).
var follow := 45.0
var top_speed := 1.6
## A finger's own size when it pushes balls aside (m).
var finger := 0.0055


static func from_dict(data: Dictionary, material: String) -> BallsSpec:
	var spec := BallsSpec.new()
	var shape := _part(data, "shape")
	spec.half.x = SafeRead.float_in(shape, "width", spec.half.x * 2.0, 0.03, 0.2) * 0.5
	spec.half.y = SafeRead.float_in(shape, "height", spec.half.y * 2.0, 0.03, 0.2) * 0.5
	spec.radius = SafeRead.float_in(shape, "radius", spec.radius, 0.002, 0.007)
	var made_of := _part(_part(data, "materials"), material if MATERIALS.has(material) else MATERIALS[0])
	spec.bounce = SafeRead.float_in(made_of, "bounce", spec.bounce, 0.0, 1.0)
	spec.rim_bounce = SafeRead.float_in(made_of, "rimBounce", spec.rim_bounce, 0.0, 1.0)
	var roll := _part(data, "roll")
	spec.dead_below = SafeRead.float_in(roll, "deadBelow", spec.dead_below, 0.0, 0.2)
	spec.resistance = SafeRead.float_in(roll, "resistance", spec.resistance, 0.0, 0.1)
	spec.drag = SafeRead.float_in(roll, "drag", spec.drag, 0.0, 5.0)
	var touch := _part(data, "touch")
	spec.follow = SafeRead.float_in(touch, "follow", spec.follow, 5.0, 200.0)
	spec.top_speed = SafeRead.float_in(touch, "topSpeed", spec.top_speed, 0.2, 5.0)
	spec.finger = SafeRead.float_in(touch, "finger", spec.finger, 0.001, 0.015)
	return spec


## As far as a ball's middle can go.
func room() -> Vector2:
	return half - Vector2.ONE * radius


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
