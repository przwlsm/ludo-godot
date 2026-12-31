class_name SandSpec
extends RefCounted
## The numbers that make one tray of sand what it is. SI units. Read from
## data/toys/sand.json, every value range-checked.
##
## A line in dry sand has one shape: a flat bottom as wide as what drew it, walls
## as steep as sand can stand, and a ridge on each side made of what was dug out.

const MATERIALS := ["white", "gold", "rose", "black"]

## Half the sand's surface (m).
var half := Vector2(0.028, 0.047)
## Steepest slope the sand can stand at (height for each metre).
var steepest := 0.67
## Share of what is dug out that ends up in the ridges; the rest packs down.
var kept := 0.75
## A fingertip: half its flat width and how deep it goes. A rake's tooth: the same.
var finger := Vector2(0.0024, 0.0019)
var tooth := Vector2(0.0004, 0.0012)
var tooth_gap := 0.0055


static func from_dict(data: Dictionary, material: String) -> SandSpec:
	var spec := SandSpec.new()
	var shape := _part(data, "shape")
	spec.half.x = SafeRead.float_in(shape, "width", spec.half.x * 2.0, 0.02, 0.2) * 0.5
	spec.half.y = SafeRead.float_in(shape, "height", spec.half.y * 2.0, 0.02, 0.2) * 0.5
	var made_of := _part(_part(data, "materials"), material if MATERIALS.has(material) else MATERIALS[0])
	spec.steepest = tan(deg_to_rad(SafeRead.float_in(made_of, "repose", 34.0, 15.0, 45.0)))
	spec.kept = SafeRead.float_in(made_of, "kept", spec.kept, 0.0, 1.0)
	var touch := _part(data, "touch")
	spec.finger.x = SafeRead.float_in(touch, "fingerWide", spec.finger.x * 2.0, 0.0, 0.02) * 0.5
	spec.finger.y = SafeRead.float_in(touch, "fingerDeep", spec.finger.y, 0.0002, 0.004)
	spec.tooth.x = SafeRead.float_in(touch, "toothWide", spec.tooth.x * 2.0, 0.0, 0.01) * 0.5
	spec.tooth.y = SafeRead.float_in(touch, "toothDeep", spec.tooth.y, 0.0002, 0.004)
	spec.tooth_gap = SafeRead.float_in(touch, "toothGap", spec.tooth_gap, 0.002, 0.02)
	return spec


## How high the ridges beside a line stand: they hold what was dug out.
func ridge(tool: Vector2) -> float:
	var dug := tool.y * tool.x + tool.y * tool.y / (2.0 * steepest)
	return sqrt(steepest * dug * kept)


## The sand's height at this distance from the middle of a fresh line.
func profile(far: float, tool: Vector2) -> float:
	var wall := -tool.y + maxf(far - tool.x, 0.0) * steepest
	var high := ridge(tool)
	return minf(wall, maxf(2.0 * high - wall, 0.0))


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
