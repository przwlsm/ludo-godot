class_name LighterView
extends ToyView
## Draws the lighter. The sparks live only here: they are seen, never played with.

const UNIT := 0.04  # m
const SPARKS := 14
const FLINT := Vector2(9.3, 14.6)  # mm: where they leave the wheel
const FALL := 9810.0  # mm/s2

var _at := PackedVector2Array()
var _speed := PackedVector2Array()
var _left := PackedFloat32Array()
var _next := 0


func _init() -> void:
	super(preload("res://src/presentation/lighter/lighter.gdshader"), preload("res://src/presentation/lighter/lighter_card.gdshader"), UNIT)
	_paint.set_shader_parameter("brushing", preload("res://assets/lighter/brushed.png"))
	_at.resize(SPARKS)
	_speed.resize(SPARKS)
	_left.resize(SPARKS)


func wear(data: Dictionary) -> void:
	var look := LighterLook.from_dict(data)
	_colour("body", look.body)
	for part: String in ["metal", "brushed", "rainbow", "engraved"]:
		_paint.set_shader_parameter(part, look.get(part))


func show_toy(toy: RefCounted, seconds: float) -> void:
	var lighter := toy as LighterToy
	var state := lighter.state
	_paint.set_shader_parameter("looks_at", lighter.looks_at * 1000.0)
	_paint.set_shader_parameter("lid", state.angle)
	_paint.set_shader_parameter("lid_way", Vector2.from_angle(state.angle))
	_paint.set_shader_parameter("wheel", state.wheel)
	_paint.set_shader_parameter("flame", state.flame * lighter.spec.tall * 1000.0)
	_paint.set_shader_parameter("lean", lighter.flame_lean)
	_paint.set_shader_parameter("flicker", lighter.spec.flicker)
	var time := lighter.time
	_paint.set_shader_parameter("beat", fposmod(time * TAU * lighter.spec.puffs(), TAU))
	_paint.set_shader_parameter("restless", 0.05 * sin(time * TAU * lighter.spec.puffs()) + 0.04 * sin(time * 7.3) + 0.03 * sin(time * 17.9 + 1.0))
	_paint.set_shader_parameter("time", fmod(time, 600.0))
	_paint.set_shader_parameter("smoke", lighter.smoke)
	_paint.set_shader_parameter("tilt", lighter.lean)
	_paint.set_shader_parameter("dark", lighter.dark)
	_fly(absf(state.wheel_speed) if state.struck > 0.0 else 0.0, clampf(seconds, 0.0, 0.03))


func _fly(wheel: float, seconds: float) -> void:
	if wheel > 0.0:
		for i in 3:
			_at[_next] = FLINT + Vector2(randf_range(-0.8, 0.8), randf_range(-0.8, 0.8))
			_speed[_next] = Vector2.from_angle(randf_range(1.0, 3.0)) * randf_range(250.0, 1100.0)
			_left[_next] = randf_range(0.03, 0.12)
			_next = (_next + 1) % SPARKS
	var lines := PackedVector4Array()
	var hot := PackedFloat32Array()
	for i in SPARKS:
		_left[i] -= seconds
		if _left[i] <= 0.0:
			continue
		_speed[i] += Vector2(0.0, -FALL * seconds)
		_speed[i] *= exp(-9.0 * seconds)
		_at[i] += _speed[i] * seconds
		var tail := _at[i] - _speed[i] * 0.009
		lines.append(Vector4(_at[i].x, _at[i].y, tail.x, tail.y))
		hot.append(clampf(_left[i] / 0.05, 0.0, 1.0))
	_paint.set_shader_parameter("sparks", lines.size())
	if not lines.is_empty():
		lines.resize(SPARKS)
		hot.resize(SPARKS)
		_paint.set_shader_parameter("spark_line", lines)
		_paint.set_shader_parameter("spark_hot", hot)
