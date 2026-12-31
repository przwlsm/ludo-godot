class_name BubbleSpec
extends RefCounted
## The numbers that make one sheet of bubbles what it is. SI units. Read from
## data/toys/bubbles.json, every value range-checked. How hard a bubble is to
## push and how it sounds follow from the rubber; see docs/bubbles-plan.md.

const COLUMNS := 4
const ROWS := 6
const COUNT := COLUMNS * ROWS
const MATERIALS := ["candy", "jelly", "night", "clay"]

## From one bubble to the next, half a bubble's width, and its height (m).
var pitch := 0.0155
var radius := 0.0062
var high := 0.0055
## The sheet's edge beyond the outer bubbles' cells (m).
var border := 0.0015

## The rubber: stiffness (Pa), wall (m), density (kg/m3).
var modulus := 2.0e6
var wall := 0.001
var density := 1150.0
## Push and depth at which it snaps, as in the formulas (5.3-8.5 and 1.8-4.5).
var push_factor := 6.5
var depth_factor := 2.8
## Push needed from behind, as a share of the push from the front.
var back := 0.6
## How quickly the rubber stops trembling (share of critical).
var damping := 0.16

## A fingertip: how soft (N/m), its hardest push (N), and how fast it comes
## down and leaves (m/s).
var tip := 1100.0
var hardest := 9.0
var down_speed := 0.26
var up_speed := 0.5
## Pushing at a bubble's rim needs this much more than in its middle.
var rim := 1.3


static func from_dict(data: Dictionary, material: String) -> BubbleSpec:
	var spec := BubbleSpec.new()
	var shape := _part(data, "shape")
	spec.pitch = SafeRead.float_in(shape, "pitch", spec.pitch, 0.008, 0.04)
	spec.radius = SafeRead.float_in(shape, "radius", spec.radius, 0.003, 0.019)
	spec.high = SafeRead.float_in(shape, "high", spec.high, 0.001, 0.015)
	spec.border = SafeRead.float_in(shape, "border", spec.border, 0.0, 0.02)
	var rubber := _part(_part(data, "materials"), material if MATERIALS.has(material) else MATERIALS[0])
	spec.modulus = SafeRead.float_in(rubber, "modulus", spec.modulus, 2.0e5, 2.0e7)
	spec.wall = SafeRead.float_in(rubber, "wall", spec.wall, 0.0003, 0.003)
	spec.density = SafeRead.float_in(rubber, "density", spec.density, 800.0, 2000.0)
	spec.damping = SafeRead.float_in(rubber, "damping", spec.damping, 0.02, 1.0)
	var snap := _part(data, "snap")
	spec.push_factor = SafeRead.float_in(snap, "pushFactor", spec.push_factor, 2.0, 15.0)
	spec.depth_factor = SafeRead.float_in(snap, "depthFactor", spec.depth_factor, 1.0, 5.0)
	spec.back = SafeRead.float_in(snap, "back", spec.back, 0.1, 1.0)
	var touch := _part(data, "touch")
	spec.tip = SafeRead.float_in(touch, "tip", spec.tip, 200.0, 6000.0)
	spec.hardest = SafeRead.float_in(touch, "hardest", spec.hardest, 1.0, 40.0)
	spec.down_speed = SafeRead.float_in(touch, "downSpeed", spec.down_speed, 0.05, 1.5)
	spec.up_speed = SafeRead.float_in(touch, "upSpeed", spec.up_speed, 0.05, 3.0)
	spec.rim = SafeRead.float_in(touch, "rim", spec.rim, 0.0, 5.0)
	return spec


## Radius of the ball the dome is cut from (m).
func ball() -> float:
	return (radius * radius + high * high) / (2.0 * high)


## The push that makes it snap (N).
func snap_push() -> float:
	return push_factor * modulus * wall * wall * wall / ball()


## How deep it is by then (m).
func snap_depth() -> float:
	return minf(depth_factor * wall, high * 0.9)


## The dome's own note once it has snapped (Hz).
func note() -> float:
	return 2.17 * sqrt(modulus / density) * wall / pow(2.0 * radius, 2.0)


## What moves when it snaps (kg): the dome, about half of it at full speed.
func mass() -> float:
	return PI * ball() * 2.0 * high * wall * density * 0.5


## Half the sheet's width and height (m).
func half() -> Vector2:
	return Vector2(COLUMNS, ROWS) * pitch * 0.5 + Vector2.ONE * border


## Middle of bubble `i`; 0 is top left, rows go right.
func middle(i: int) -> Vector2:
	return Vector2((i % COLUMNS) - (COLUMNS - 1) * 0.5, (ROWS - 1) * 0.5 - (i / COLUMNS)) * pitch


## The bubble under a place, -1 for none.
func at(place: Vector2) -> int:
	var column := roundi(place.x / pitch + (COLUMNS - 1) * 0.5)
	var row := roundi((ROWS - 1) * 0.5 - place.y / pitch)
	if column < 0 or column >= COLUMNS or row < 0 or row >= ROWS:
		return -1
	var i := row * COLUMNS + column
	return i if place.distance_to(middle(i)) < radius * 1.12 else -1


## The same bubble seen from the other side.
static func behind(i: int) -> int:
	return (i / COLUMNS) * COLUMNS + COLUMNS - 1 - i % COLUMNS


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
