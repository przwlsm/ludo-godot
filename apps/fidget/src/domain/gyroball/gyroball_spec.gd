class_name GyroballSpec
extends RefCounted
## A ball held in the hand with a heavy wheel inside. SI units, speeds in rad/s.
## Read from data/toys/gyroball.json, range-checked. Sources: docs/gyroball-plan.md.

const MATERIALS := ["blue", "amber", "ruby", "ice", "aurora"]
const LAMPS := 7

## The wheel's axle rolls round a groove: so many turns of the wheel for one circle
## of the wrist (groove 60 mm, axle 2 mm).
var ratio := 30.0
var assist := 1.3  # a phone is harder to circle than a ball
var lift := 100.0  # rad/s2 a firm wrist gives
var coast := 6.0  # rad/s2 it loses however slow,
var air := 0.031  # and 1/s by its speed
var brake := 700.0  # rad/s2 under a finger
var fastest := 1000.0
var first_lamp := 100.0  # rad/s that lights the first, and what each further one needs
var next_lamp := 85.0


static func from_dict(data: Dictionary, material: String) -> GyroballSpec:
	var spec := GyroballSpec.new()
	var wheel := _part(data, "wheel")
	spec.ratio = SafeRead.float_in(wheel, "ratio", spec.ratio, 5.0, 100.0)
	spec.assist = SafeRead.float_in(wheel, "assist", spec.assist, 0.5, 4.0)
	spec.coast = SafeRead.float_in(wheel, "coast", spec.coast, 0.5, 200.0)
	spec.air = SafeRead.float_in(wheel, "air", spec.air, 0.0, 2.0)
	spec.brake = SafeRead.float_in(wheel, "brake", spec.brake, 10.0, 5000.0)
	spec.fastest = SafeRead.float_in(wheel, "fastest", spec.fastest, 100.0, 2100.0)
	spec.lift = SafeRead.float_in(_part(_part(data, "materials"), material), "lift", spec.lift, 5.0, 1000.0)
	var lamps := _part(data, "lamps")
	spec.first_lamp = SafeRead.float_in(lamps, "first", spec.first_lamp, 10.0, 1000.0)
	spec.next_lamp = SafeRead.float_in(lamps, "next", spec.next_lamp, 5.0, 500.0)
	return spec


## How many lamps burn at this speed: 0 to LAMPS, with parts.
func lamps_at(spin: float) -> float:
	return clampf((spin - first_lamp) / next_lamp + 1.0, 0.0, LAMPS)


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
