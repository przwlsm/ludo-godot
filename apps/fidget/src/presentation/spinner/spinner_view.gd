class_name SpinnerView
extends ToyView

const PARTS := preload("res://assets/spinner/swept_parts.png")
const SLOPE := preload("res://assets/spinner/swept_slope.png")


func _init() -> void:
	super(preload("res://src/presentation/spinner/spinner.gdshader"), preload("res://src/presentation/spinner/spinner_card.gdshader"), SpinnerShape.HALF)
	_paint.set_shader_parameter("swept_parts", PARTS)
	_paint.set_shader_parameter("swept_slope", SLOPE)


func wear(data: Dictionary) -> void:
	var look := SpinnerLook.from_dict(data)
	for part: String in ["body", "ring", "glow"]:
		_colour(part, look.get(part))
	for part: String in ["metal", "rough", "brushed"]:
		_paint.set_shader_parameter(part, look.get(part))


func show_toy(toy: RefCounted, seconds: float) -> void:
	var spinner := toy as SpinnerToy
	var turned := spinner.state.seen_spin * shown_for(seconds)
	_paint.set_shader_parameter("angle", spinner.state.angle - turned * 0.5)
	_paint.set_shader_parameter("cage", spinner.cage - turned * 0.3)
	_paint.set_shader_parameter("smear", minf(rad_to_deg(absf(turned)), 120.0))
	_paint.set_shader_parameter("wobble", spinner.state.wobble)
	_paint.set_shader_parameter("tilt", spinner.lean)
	_paint.set_shader_parameter("dark", spinner.dark)
	_paint.set_shader_parameter("pressed", 1.0 if spinner.cap_held() else 0.0)
