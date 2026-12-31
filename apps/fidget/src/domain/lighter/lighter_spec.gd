class_name LighterSpec
extends RefCounted
## The numbers that make one flip lighter what it is. SI units, angles in rad.
## Read from data/toys/lighter.json, every value range-checked. Places are
## measured from the middle of the line where the lid meets the case.

const MATERIALS := ["chrome", "brass", "black", "rainbow"]

## The parts, measured in a photograph (docs/lighter-plan.md).
const HALF_WIDE := 0.019
const CASE_DEEP := 0.0356
const LID_TALL := 0.0217
const HINGE := Vector2(-0.0196, 0.0003)
const WHEEL := Vector2(0.0119, 0.0119)
const WHEEL_RADIUS := 0.0043
const FLAME_FROM := Vector2(-0.001, 0.021)
const OPENS_TO := 2.95

## The cam's spring pushes the lid shut below `slips` and open above it (rad/s2).
var spring := 1500.0
var slips := 0.61
var drag := 2.0
var bounce := 0.2
var bounce_open := 0.15
## The wheel must turn this fast (rad/s) for this far (rad) to light the wick.
var lights := 22.0
var stroke := 0.7
## The flint brakes the wheel (rad/s2).
var brake := 900.0
## The flame above the chimney (m), and how soon it stands or is gone (1/s).
var tall := 0.032
var flicker := 0.4
var grows := 9.0
## The lid puts it out when it is this far shut.
var smothers := 1.15


static func from_dict(data: Dictionary) -> LighterSpec:
	var spec := LighterSpec.new()
	var lid := _part(data, "lid")
	spec.spring = SafeRead.float_in(lid, "spring", spec.spring, 100.0, 10000.0)
	spec.slips = SafeRead.float_in(lid, "slips", spec.slips, 0.1, 1.5)
	spec.drag = SafeRead.float_in(lid, "drag", spec.drag, 0.0, 50.0)
	spec.bounce = SafeRead.float_in(lid, "bounce", spec.bounce, 0.0, 0.6)
	spec.bounce_open = SafeRead.float_in(lid, "bounceOpen", spec.bounce_open, 0.0, 0.6)
	var wheel := _part(data, "wheel")
	spec.lights = SafeRead.float_in(wheel, "lights", spec.lights, 1.0, 200.0)
	spec.stroke = SafeRead.float_in(wheel, "stroke", spec.stroke, 0.1, 6.0)
	spec.brake = SafeRead.float_in(wheel, "brake", spec.brake, 50.0, 10000.0)
	var fire := _part(data, "flame")
	spec.tall = SafeRead.float_in(fire, "tall", spec.tall, 0.005, 0.06)
	spec.flicker = SafeRead.float_in(fire, "flicker", spec.flicker, 0.0, 1.0)
	return spec


## The push of the cam on the lid (rad/s2).
func snap(angle: float) -> float:
	return spring * tanh((angle - slips) / 0.12)


## How often a flame this wide sheds its puffs (Hz): 1.5 / sqrt(width in m).
func puffs() -> float:
	return 1.5 / sqrt(0.0085)


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
