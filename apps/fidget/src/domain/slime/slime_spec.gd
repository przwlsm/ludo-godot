class_name SlimeSpec
extends RefCounted
## The numbers that make one slab of slime what it is. SI units. Read from
## data/toys/slime.json, every value range-checked.

const MATERIALS := ["pearl", "glitter", "lime", "violet", "galaxy"]
const COLUMNS := 27
const ROWS := 45
const COUNT := COLUMNS * ROWS
const DENTS := 20
const BUBBLES := 14

## Half the slab, and its round corners (m).
var half := Vector2(0.030, 0.051)
var corner := 0.010
## Slime gives like rubber for a moment and then flows: it forgets a pull in
## this time (s). Viscosity over stiffness.
var forgets := 0.48
## How fast a dent levels out by its own weight (1/s).
var levels := 0.06
## How far round a finger the slime moves along (m).
var along := 0.013
## Pulled further than this it lets the finger slip (m).
var tears := 0.013
## A let go pull runs back this quickly (1/s); the surface quivers (rad/s) and
## calms at this share of critical.
var recoils := 14.0
var quiver := 62.0
var calm := 0.24
## A finger's dent (m).
var deep := 0.0042
var wide := 0.0075


static func from_dict(data: Dictionary, material: String) -> SlimeSpec:
	var spec := SlimeSpec.new()
	var made_of := _part(_part(data, "materials"), material if MATERIALS.has(material) else MATERIALS[0])
	var stiff := SafeRead.float_in(made_of, "stiffness", 1546.0, 50.0, 100000.0)
	var thick := SafeRead.float_in(made_of, "viscosity", 745.0, 5.0, 100000.0)
	spec.forgets = clampf(thick / stiff, 0.05, 5.0)
	# A dent three finger widths long in a deep, heavy liquid: weight / (2 viscosity k).
	spec.levels = clampf(1100.0 * 9.81 / (2.0 * thick * TAU / 0.05), 0.004, 3.0)
	var touch := _part(data, "touch")
	spec.along = SafeRead.float_in(touch, "along", spec.along, 0.004, 0.04)
	spec.tears = SafeRead.float_in(touch, "tears", spec.tears, 0.002, 0.05)
	spec.recoils = SafeRead.float_in(touch, "recoils", spec.recoils, 1.0, 60.0)
	spec.deep = SafeRead.float_in(touch, "deep", spec.deep, 0.001, 0.008)
	spec.wide = SafeRead.float_in(touch, "wide", spec.wide, 0.003, 0.02)
	spec.quiver = SafeRead.float_in(touch, "quiver", spec.quiver, 10.0, 200.0)
	spec.calm = SafeRead.float_in(touch, "calm", spec.calm, 0.05, 2.0)
	return spec


## Where a piece of slime lay at first (m).
func home(which: int) -> Vector2:
	var cell := Vector2(which % COLUMNS, which / COLUMNS)
	return Vector2(cell.x / (COLUMNS - 1) * 2.0 - 1.0, 1.0 - cell.y / (ROWS - 1) * 2.0) * half


## 0 at the wall, where slime sticks, 1 a little away from it.
func free_at(at: Vector2) -> float:
	var room := half - at.abs()
	return smoothstep(0.0, 0.008, minf(room.x, room.y))


## The note of a bubble this large as it bursts (Hz): Minnaert's law.
static func bubble_note(radius: float) -> float:
	return clampf(3.26 / maxf(radius, 0.0005), 200.0, 4000.0)


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
