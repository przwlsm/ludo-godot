class_name LockView
extends ToyView

const UNIT := 0.03  # m


func _init() -> void:
	super(preload("res://src/presentation/lock/lock.gdshader"), preload("res://src/presentation/lock/lock_card.gdshader"), UNIT)
	_paint.set_shader_parameter("dial_ink", preload("res://assets/lock/dial.png"))
	_paint.set_shader_parameter("digits", preload("res://assets/lock/digits.png"))


func wear(data: Dictionary) -> void:
	for part: String in ["body", "dial", "ink", "pointer"]:
		_colour(part + "_colour", SafeRead.color(data, part, Color.GRAY))


func show_toy(toy: RefCounted, _seconds: float) -> void:
	var lock := toy as LockToy
	var state := lock.state
	_paint.set_shader_parameter("looks_at", LockToy.LOOKS_AT * 1000.0)
	_paint.set_shader_parameter("dial", wrapf(state.dial, -PI, PI))
	_paint.set_shader_parameter("out_by", state.out * 1000.0)
	_paint.set_shader_parameter("code", Vector3i(state.code[0], state.code[1], state.code[2]))
	_paint.set_shader_parameter("found", Vector3(lock.found[0], lock.found[1], lock.found[2]))
	_paint.set_shader_parameter("tilt", lock.lean)
	_paint.set_shader_parameter("dark", lock.dark)
