class_name PenSpec
extends RefCounted
## The numbers that make one click pen what it is. SI units. Read from
## data/toys/pen.json, every value range-checked.
##
## The button's way down: 0 is up, `latched` is where it stays while the pen
## writes, at `tooth` the cam slips to its next notch, at `bottom` it is stopped.

const MATERIALS := ["clear", "amber", "coral", "brass"]

var latched := 0.0035
var tooth := 0.0050
var bottom := 0.0060
## Half the pen's length and its thickness (m).
var half_length := 0.056
var radius := 0.0056

## The spring: how hard it already pushes with the button up (N), and how much
## harder for each metre.
var preload_force := 0.9
var stiffness := 350.0
## Button, cam and refill together (kg), and what slows them (N s/m).
var mass := 0.0022
var drag := 0.45
var bounce := 0.22
## A fingertip: how much it gives (N/m), its hardest push (N), how fast it comes
## down and goes away (m/s).
var tip := 1500.0
var hardest := 9.0
var down_speed := 0.2
var up_speed := 0.6


static func from_dict(data: Dictionary, material: String) -> PenSpec:
	var spec := PenSpec.new()
	var cam := _part(data, "cam")
	spec.bottom = SafeRead.float_in(cam, "bottom", spec.bottom, 0.003, 0.012)
	spec.tooth = SafeRead.float_in(cam, "tooth", spec.tooth, 0.002, spec.bottom)
	spec.latched = SafeRead.float_in(cam, "latched", spec.latched, 0.001, spec.tooth)
	var made_of := _part(_part(data, "materials"), material if MATERIALS.has(material) else MATERIALS[0])
	spec.preload_force = SafeRead.float_in(made_of, "preload", spec.preload_force, 0.1, 5.0)
	spec.stiffness = SafeRead.float_in(made_of, "stiffness", spec.stiffness, 20.0, 2000.0)
	spec.mass = SafeRead.float_in(made_of, "mass", spec.mass, 0.0005, 0.02)
	var move := _part(data, "move")
	spec.drag = SafeRead.float_in(move, "drag", spec.drag, 0.0, 5.0)
	spec.bounce = SafeRead.float_in(move, "bounce", spec.bounce, 0.0, 0.8)
	var touch := _part(data, "touch")
	spec.tip = SafeRead.float_in(touch, "tip", spec.tip, 200.0, 10000.0)
	spec.hardest = SafeRead.float_in(touch, "hardest", spec.hardest, 4.0, 40.0)
	spec.down_speed = SafeRead.float_in(touch, "downSpeed", spec.down_speed, 0.02, 2.0)
	spec.up_speed = SafeRead.float_in(touch, "upSpeed", spec.up_speed, 0.05, 3.0)
	return spec


## How hard the spring pushes back with the button this far down (N).
func push_back(down: float) -> float:
	return preload_force + stiffness * down


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
