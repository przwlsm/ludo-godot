class_name SwitchesSpec
extends RefCounted
## The numbers of six switches on one panel. SI units. Read from
## data/toys/switches.json, every value range-checked. Sources: docs/switches-plan.md.

const MATERIALS := ["steel", "brass", "ivory", "night"]
## The five that snap over, and the two that are pressed in.
enum Part { TOGGLE, LEVER, ROCKER, COVER, ROTARY, BUTTON, KEY }
const SNAPS := 5
const NAMES: Array[String] = ["toggle", "lever", "rocker", "cover", "rotary", "button", "key"]

const BUTTON_DEEP := 0.0052
const BUTTON_CATCH := 0.0046
const BUTTON_RESTS := 0.0027  # latched
const KEY_DEEP := 0.0040
const KEY_CLICK := 0.0022
const KEY_AGAIN := 0.0016  # it must come up to here before it clicks again

## How sharply each one leaves the middle (1/s): sqrt(torque / (angle x inertia)).
var rate := PackedFloat32Array([480.0, 480.0, 2200.0, 350.0, 275.0])
## How fast a tapping finger pushes it to the middle (half throws a second).
var push := PackedFloat32Array([24.0, 24.0, 34.0, 14.0, 8.0])
var friction := 0.12  # share of the rate that is lost as damping
var springy := 0.30  # what is left of the speed after it lands
var button_down := 0.060  # s a finger takes to press it in
var key_down := 0.032
var button_out := 380.0  # m/s2 its spring throws it back
var key_out := 330.0


static func from_dict(data: Dictionary, _material: String) -> SwitchesSpec:
	var spec := SwitchesSpec.new()
	for i in SNAPS:
		var part := _part(data, NAMES[i])
		spec.rate[i] = SafeRead.float_in(part, "rate", spec.rate[i], 40.0, 3000.0)
		spec.push[i] = SafeRead.float_in(part, "push", spec.push[i], 2.0, 200.0)
	var all := _part(data, "all")
	spec.friction = SafeRead.float_in(all, "friction", spec.friction, 0.0, 1.0)
	spec.springy = SafeRead.float_in(all, "springy", spec.springy, 0.0, 0.7)
	var button := _part(data, "button")
	spec.button_down = SafeRead.float_in(button, "down", spec.button_down, 0.01, 0.5)
	spec.button_out = SafeRead.float_in(button, "out", spec.button_out, 20.0, 3000.0)
	var key := _part(data, "key")
	spec.key_down = SafeRead.float_in(key, "down", spec.key_down, 0.01, 0.5)
	spec.key_out = SafeRead.float_in(key, "out", spec.key_out, 20.0, 3000.0)
	return spec


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
