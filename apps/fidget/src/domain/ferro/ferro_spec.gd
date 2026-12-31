class_name FerroSpec
extends RefCounted
## The numbers that make one dish of magnetic liquid what it is. SI units. Read
## from data/toys/ferro.json, every value range-checked.

const COUNT := 36
const MATERIALS := ["black", "night", "gold", "violet"]

## Half the dish's floor and its round corners (m).
var half := Vector2(0.028, 0.047)
var corner := 0.012
## The liquid is made of lumps. This far apart they rest: alone, and magnetised.
var apart := 0.0057
var apart_magnetised := 0.0061
## How hard lumps push apart and hold together (m/s2), and what slows them (1/s).
var push := 22.0
var hold := 7.0
var drag := 20.0
## The share of gravity a thin film feels: it clings to the dish.
var slide := 0.35

## The magnet under a finger: its pull (m/s2), how deep it is (m), and how
## quickly it is brought up (1/s).
var pull := 42.0
var deep := 0.013
var bring := 9.0
## Spikes stand up only above this share of the full field, and are full here.
var spikes_from := 0.28
var spikes_full := 0.46
## A spike quivers this quickly (rad/s) and calms at this share of critical.
var quiver := 111.0
var calm := 0.16


static func from_dict(data: Dictionary, material: String) -> FerroSpec:
	var spec := FerroSpec.new()
	var shape := _part(data, "shape")
	spec.half.x = SafeRead.float_in(shape, "width", spec.half.x * 2.0, 0.03, 0.2) * 0.5
	spec.half.y = SafeRead.float_in(shape, "height", spec.half.y * 2.0, 0.03, 0.2) * 0.5
	spec.corner = SafeRead.float_in(shape, "corner", spec.corner, 0.001, 0.015)
	var liquid := _part(data, "liquid")
	spec.apart = SafeRead.float_in(liquid, "apart", spec.apart, 0.003, 0.008)
	spec.apart_magnetised = SafeRead.float_in(liquid, "apartMagnetised", spec.apart_magnetised, 0.003, 0.010)
	spec.push = SafeRead.float_in(liquid, "push", spec.push, 1.0, 40.0)
	spec.hold = SafeRead.float_in(liquid, "hold", spec.hold, 0.0, 20.0)
	spec.slide = SafeRead.float_in(liquid, "slide", spec.slide, 0.0, 1.0)
	var magnet := _part(data, "magnet")
	spec.pull = SafeRead.float_in(magnet, "pull", spec.pull, 1.0, 120.0)
	spec.deep = SafeRead.float_in(magnet, "deep", spec.deep, 0.004, 0.03)
	spec.bring = SafeRead.float_in(magnet, "bring", spec.bring, 1.0, 60.0)
	var spikes := _part(data, "spikes")
	spec.spikes_from = SafeRead.float_in(spikes, "from", spec.spikes_from, 0.0, 0.9)
	spec.spikes_full = SafeRead.float_in(spikes, "full", spec.spikes_full, spec.spikes_from + 0.05, 1.0)
	spec.quiver = SafeRead.float_in(spikes, "quiver", spec.quiver, 20.0, 200.0)
	spec.calm = SafeRead.float_in(spikes, "calm", spec.calm, 0.02, 1.0)
	var made_of := _part(_part(data, "materials"), material if MATERIALS.has(material) else MATERIALS[0])
	spec.drag = SafeRead.float_in(made_of, "drag", spec.drag, 4.0, 80.0)
	return spec


## The field this far from the magnet's middle, as a share of the most.
func field(far: float) -> float:
	var x := far / deep
	return pow(1.0 + x * x, -1.5)


## How tall a spike stands in this field, 0..1: nothing, then suddenly a lot.
func spike(of_field: float) -> float:
	return smoothstep(spikes_from, spikes_full, of_field) * (0.6 + 0.4 * of_field)


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
