class_name BowlSpec
extends RefCounted
## The numbers that make one singing bowl what it is. SI units. Read from
## data/toys/bowl.json, every value range-checked.
##
## A struck bowl sounds several notes at once. In the lowest its rim bends into
## an ellipse, in the next into three lobes, then four and so on. Each note is a
## pair a little apart, because no bowl is quite round: that is the slow beating.

const MATERIALS := ["bronze", "moon", "deep", "crystal"]
const NOTES := 5

## Each note (Hz), how fast it fades (dB a second), how loud a full strike makes
## it at first (dB under the loudest), and how far its pair lies apart (Hz).
var hertz := PackedFloat32Array([361.0, 999.0, 1868.0, 2884.0, 4094.0])
var fades := PackedFloat32Array([1.2, 1.5, 2.5, 3.4, 6.7])
var levels := PackedFloat32Array([0.0, -2.0, -2.0, -10.0, -19.0])
var split := 0.9
## The real rim's radius (m), and how large it is shown.
var radius := 0.057
var shown := 0.025

## Rubbing: how quickly the note grows (1/s), the slowest rub that sings, where it
## begins to fail and where the mallet chatters (m/s along the rim).
var grow := 1.9
var slowest := 0.05
var fails := 0.55
var chatters := 0.75
## How closely the turning pattern follows the mallet (1/s).
var turns := 7.0
## A resting finger or mallet stops the bowl (dB a second).
var stops := 40.0


static func from_dict(data: Dictionary, material: String) -> BowlSpec:
	var spec := BowlSpec.new()
	var made_of := _part(_part(data, "materials"), material if MATERIALS.has(material) else MATERIALS[0])
	spec.hertz = _five(made_of, "notes", spec.hertz, 60.0, 12000.0)
	spec.fades = _five(made_of, "fades", spec.fades, 0.3, 200.0)
	spec.levels = _five(made_of, "levels", spec.levels, -80.0, 0.0)
	spec.split = SafeRead.float_in(made_of, "split", spec.split, 0.0, 10.0)
	spec.radius = SafeRead.float_in(made_of, "radius", spec.radius, 0.02, 0.3)
	spec.shown = SafeRead.float_in(_part(data, "shape"), "shown", spec.shown, 0.01, 0.1)
	var rub := _part(data, "rub")
	spec.grow = SafeRead.float_in(rub, "grow", spec.grow, 0.1, 20.0)
	spec.slowest = SafeRead.float_in(rub, "slowest", spec.slowest, 0.005, 0.5)
	spec.chatters = SafeRead.float_in(rub, "chatters", spec.chatters, 0.2, 5.0)
	spec.fails = spec.chatters * 0.73
	spec.turns = SafeRead.float_in(rub, "turns", spec.turns, 0.0, 50.0)
	spec.stops = SafeRead.float_in(_part(data, "touch"), "stops", spec.stops, 1.0, 500.0)
	return spec


## How well a mallet at this speed (m/s) makes the bowl sing, 0..1.
func sings_at(speed: float) -> float:
	var v := absf(speed)
	return smoothstep(slowest * 0.5, slowest * 1.6, v) * (1.0 - smoothstep(fails, chatters, v))


## How far apart the ripples lie that the lowest note makes on water (m): waves
## held by surface tension.
func ripple() -> float:
	var turning := TAU * hertz[0]
	return TAU / pow(turning * turning * 998.0 / 0.072, 1.0 / 3.0)


static func _five(data: Dictionary, key: String, fallback: PackedFloat32Array, least: float, most: float) -> PackedFloat32Array:
	var listed: Variant = data.get(key)
	if not listed is Array or listed.size() != NOTES:
		return fallback
	var out := PackedFloat32Array()
	for i in NOTES:
		out.append(SafeRead.float_in({"one": listed[i]}, "one", fallback[i], least, most))
	return out


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
