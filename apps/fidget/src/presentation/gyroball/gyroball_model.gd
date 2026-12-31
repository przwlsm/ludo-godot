class_name GyroballModel
extends Node3D
## The ball, built to the measured sizes: shell, opening, wheel. Centimetres, the
## wheel's middle at zero.

const TABLE := -3.0
const LEANS := 0.13  # rad it is tipped by the wrist that circles it
const FOLLOWS := 0.55  # how far it turns with the phone
const EXPOSURE := 1.0 / 45.0  # s an eye gathers light

var _body := Node3D.new()
var _shell := ShaderMaterial.new()
var _wheel := ShaderMaterial.new()
var _ground := ShaderMaterial.new()
var _bloom := ShaderMaterial.new()
var _shine: MeshInstance3D
var _slow := Color.RED
var _fast := Color.BLUE
var _drift := 0.0


func _init(studio: Texture2D) -> void:
	_shell.shader = preload("res://src/presentation/gyroball/gyroball_shell.gdshader")
	_wheel.shader = preload("res://src/presentation/gyroball/gyroball_wheel.gdshader")
	_ground.shader = preload("res://src/presentation/gyroball/gyroball_ground.gdshader")
	_bloom.shader = preload("res://src/presentation/gyroball/gyroball_bloom.gdshader")
	for paint: ShaderMaterial in [_shell, _wheel]:
		paint.set_shader_parameter("studio", studio)
	add_child(_body)
	Solid.part(_body, Solid.turned(_outline(), 80), _shell)
	Solid.part(_body, Solid.turned(_cap()), _wheel)
	Solid.part(self, _disc(1.8, 6.4), _ground, Vector3(0.0, TABLE, 0.0)).sorting_offset = -10.0
	_shine = Solid.part(_body, _disc(0.0, 3.4), _bloom, Vector3(0.0, 2.6, 0.0))
	_shine.sorting_offset = 10.0


func wear(look: Dictionary) -> void:
	var body := Solid.light_of(SafeRead.color(look, "body", Color.BLUE))
	var metal := SafeRead.float_in(look, "metal", 0.0, 0.0, 1.0)
	_shell.set_shader_parameter("colour", body)
	_shell.set_shader_parameter("is_metal", metal)
	_ground.set_shader_parameter("through", body * (1.0 - metal))
	for paint: ShaderMaterial in [_shell, _wheel]:
		paint.set_shader_parameter("wheel_colour", Solid.light_of(SafeRead.color(look, "wheel", Color.BLACK)))
		paint.set_shader_parameter("wheel_metal", metal)
	_slow = SafeRead.color(look, "glow", Color.RED)
	_fast = SafeRead.color(look, "glowFast", Color.BLUE)


func show_toy(toy: GyroballToy, seconds: float) -> void:
	var state := toy.state
	var tips := clampf(absf(state.ring_speed) / 10.0, 0.0, 1.0) * LEANS
	_body.rotation = Vector3(-toy.lean.y * FOLLOWS + sin(state.ring_angle) * tips, 0.0, -toy.lean.x * FOLLOWS + cos(state.ring_angle) * tips)
	_drift = fposmod(_drift + seconds * 5.0, TAU * 4.0)
	var lamp := Solid.light_of(_slow.lerp(_fast, smoothstep(0.35, 0.95, toy.glow)))
	var glow := toy.glow * (1.0 + 0.5 * toy.dark)
	for paint: ShaderMaterial in [_shell, _wheel]:
		paint.set_shader_parameter("turn_at", state.wheel_angle)
		paint.set_shader_parameter("blur", state.spin * EXPOSURE)
		paint.set_shader_parameter("drift", _drift)
		paint.set_shader_parameter("lamps", toy.lamps)
		paint.set_shader_parameter("tilt", toy.lean)
		paint.set_shader_parameter("dark", toy.dark)
	for paint: ShaderMaterial in [_shell, _wheel, _ground, _bloom]:
		paint.set_shader_parameter("axle", state.ring_angle)
		paint.set_shader_parameter("lamp_colour", lamp)
	_shine.visible = glow > 0.12
	for paint: ShaderMaterial in [_shell, _ground, _bloom]:
		paint.set_shader_parameter("glow", glow)


## From the foot up the outside, over the thick lip and down into the opening.
static func _outline() -> Array:
	var line := [[0.0, -2.95], [1.5, -2.95]]
	for i in 15:
		var way := lerpf(-1.0, 0.97, i / 14.0)
		line.append([3.42 * pow(cos(way), 0.80), 2.95 * sin(way) + 0.12])
	line.append_array([[2.10, 2.60], [2.02, 2.52], [1.98, 2.38], [1.97, 1.0]])
	return line


## The part of the wheel that can be seen through the opening; the shell draws the rest.
static func _cap() -> Array:
	var line := []
	for i in 19:
		var way := lerpf(0.30, PI * 0.5, i / 18.0)
		line.append([2.35 * cos(way), 2.35 * sin(way)])
	return line


static func _disc(inner: float, outer: float) -> ArrayMesh:
	return Solid.turned([[outer, 0.0], [inner, 0.0]], 48)
