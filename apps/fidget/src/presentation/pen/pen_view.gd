class_name PenView
extends ToyView

const UNIT := 0.05  # m

var _cam := 0.0


func _init() -> void:
	super(preload("res://src/presentation/pen/pen.gdshader"), preload("res://src/presentation/pen/pen_card.gdshader"), UNIT)


func wear(data: Dictionary) -> void:
	var look := PenLook.from_dict(data)
	for part: String in ["body", "glow", "trim"]:
		_colour(part, look.get(part))
	_paint.set_shader_parameter("clear", look.clear)
	_paint.set_shader_parameter("metal", look.metal)


func show_toy(toy: RefCounted, seconds: float) -> void:
	var pen := toy as PenToy
	# The cam slips round in a few hundredths of a second, just seen.
	_cam = lerpf(_cam, pen.state.cam, 1.0 - exp(-seconds * 45.0))
	_paint.set_shader_parameter("size", Vector2(pen.spec.radius, pen.spec.half_length) / unit)
	_paint.set_shader_parameter("press", pen.state.down / unit)
	_paint.set_shader_parameter("cam", _cam * TAU / 8.0)
	_paint.set_shader_parameter("hop", pen.hop / unit)
	_paint.set_shader_parameter("tilt", pen.lean)
	_paint.set_shader_parameter("dark", pen.dark)
