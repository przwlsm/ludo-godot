class_name SliderView
extends ToyView

const UNIT := 0.05  # m


func _init() -> void:
	super(preload("res://src/presentation/slider/slider.gdshader"), preload("res://src/presentation/slider/slider_card.gdshader"), UNIT)


func wear(data: Dictionary) -> void:
	var look := SliderLook.from_dict(data)
	for part: String in ["body", "middle", "low", "base", "glow"]:
		_colour(part, look.get(part))
	_paint.set_shader_parameter("rough", look.rough)


func show_toy(toy: RefCounted, _seconds: float) -> void:
	var slider := toy as SliderToy
	_paint.set_shader_parameter("plate", slider.spec.half / unit)
	_paint.set_shader_parameter("magnets", Vector2(slider.spec.across, slider.spec.pitch) / unit)
	_paint.set_shader_parameter("shift", slider.state.place / unit)
	_paint.set_shader_parameter("angle", slider.state.angle)
	_paint.set_shader_parameter("tilt", slider.lean)
	_paint.set_shader_parameter("dark", slider.dark)
