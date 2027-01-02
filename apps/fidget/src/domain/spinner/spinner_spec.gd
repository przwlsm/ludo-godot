class_name SpinnerSpec
extends RefCounted
## The numbers that make one spinner what it is: its material's weight, its
## bearing, the air, and how a finger grips it. SI units. Read from
## data/toys/spinner.json, every value range-checked.

const MATERIALS := ["steel", "brass", "ceramic", "plastic", "gold"]

var material := "steel"
## Resistance to speeding up or slowing down (kg m2).
var inertia := 1.0e-4
## Constant bearing friction lying flat (N m). It gives the real dead stop.
var bearing := 1.3e-4
## Friction that grows with speed (N m s).
var grease := 0.0
## Air drag, growing with speed squared (N m s2).
var drag := 1.3e-9
var arm_reach := 0.0405
var cap_radius := 0.0125

## How hard a finger can speed up, stop, or just brush the arms (rad/s2).
var push := 1600.0
var brake := 260.0
var graze := 6.0
var cap_brake := 16.0
## A flick may leave the spinner this many times faster than the finger moved.
var assist := 1.25
## A finger turning slower than this (rad/s) is holding, not flicking.
var still_below := 3.0
var top_speed := 220.0

## Share of the bearing's friction that follows the load on it.
var load_from_tilt := 0.5
var wobble_hz := 8.0
var wobble_damping := 0.16
var wobble_turn := 0.55
var wobble_push := 0.9
var wobble_most := 0.14
## Slowing from a hand held over the screen (rad/s2).
var hand_brake := 9.0


static func from_dict(data: Dictionary, material_name: String) -> SpinnerSpec:
	var spec := SpinnerSpec.new()
	spec.material = material_name if MATERIALS.has(material_name) else MATERIALS[0]
	var shape := _part(data, "shape")
	spec.arm_reach = SafeRead.float_in(shape, "armReach", spec.arm_reach, 0.01, 0.2)
	spec.cap_radius = SafeRead.float_in(shape, "capRadius", spec.cap_radius, 0.001, 0.1)
	var made_of := _part(_part(data, "materials"), spec.material)
	spec.inertia = SafeRead.float_in(shape, "volumeMoment", 1.36e-8, 1e-10, 1e-5) * SafeRead.float_in(made_of, "density", 7850.0, 100.0, 25000.0)
	spec.bearing = SafeRead.float_in(made_of, "bearing", spec.bearing, 0.0, 0.1)
	spec.grease = SafeRead.float_in(made_of, "grease", spec.grease, 0.0, 0.1)
	spec.drag = SafeRead.float_in(_part(data, "air"), "drag", spec.drag, 0.0, 0.001)
	var touch := _part(data, "touch")
	spec.push = SafeRead.float_in(touch, "push", spec.push, 1.0, 20000.0)
	spec.brake = SafeRead.float_in(touch, "brake", spec.brake, 1.0, 20000.0)
	spec.graze = SafeRead.float_in(touch, "graze", spec.graze, 0.0, 1000.0)
	spec.cap_brake = SafeRead.float_in(touch, "capBrake", spec.cap_brake, 0.0, 1000.0)
	spec.assist = SafeRead.float_in(touch, "assist", spec.assist, 1.0, 3.0)
	spec.still_below = SafeRead.float_in(touch, "stillBelow", spec.still_below, 0.0, 50.0)
	spec.top_speed = SafeRead.float_in(touch, "topSpeed", spec.top_speed, 10.0, 1000.0)
	var motion := _part(data, "motion")
	spec.load_from_tilt = SafeRead.float_in(motion, "loadFromTilt", spec.load_from_tilt, 0.0, 1.0)
	spec.wobble_hz = SafeRead.float_in(motion, "wobbleHz", spec.wobble_hz, 0.5, 30.0)
	spec.wobble_damping = SafeRead.float_in(motion, "wobbleDamping", spec.wobble_damping, 0.01, 2.0)
	spec.wobble_turn = SafeRead.float_in(motion, "wobbleTurn", spec.wobble_turn, 0.0, 10.0)
	spec.wobble_push = SafeRead.float_in(motion, "wobblePush", spec.wobble_push, 0.0, 10.0)
	spec.wobble_most = SafeRead.float_in(motion, "wobbleMost", spec.wobble_most, 0.0, 0.5)
	spec.hand_brake = SafeRead.float_in(motion, "handBrake", spec.hand_brake, 0.0, 200.0)
	return spec


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
