class_name BowlView
extends ToyView

const UNIT := 0.025  # m


func _init() -> void:
	super(preload("res://src/presentation/bowl/bowl.gdshader"), preload("res://src/presentation/bowl/bowl_card.gdshader"), UNIT)
	_paint.set_shader_parameter("hammered", preload("res://assets/bowl/hammered.png"))


func wear(data: Dictionary) -> void:
	var look := BowlLook.from_dict(data)
	for part: String in ["body", "worn", "glow", "cloth"]:
		_colour(part, look.get(part))
	_paint.set_shader_parameter("clear", look.clear)


func show_toy(toy: RefCounted, _seconds: float) -> void:
	var bowl := toy as BowlToy
	var high := 0.0
	for i in range(1, BowlSpec.NOTES):
		high += bowl.state.strength(i)
	_paint.set_shader_parameter("sings", bowl.state.strength(0))
	_paint.set_shader_parameter("rings", minf(high, 1.0))
	_paint.set_shader_parameter("points", bowl.state.points())
	_paint.set_shader_parameter("ripple", bowl.spec.ripple() / unit)
	_paint.set_shader_parameter("time", fmod(bowl.time, 400.0 * PI))
	_paint.set_shader_parameter("mallet", Vector3(cos(bowl.mallet), sin(bowl.mallet), bowl.mallet_seen))
	_paint.set_shader_parameter("tilt", bowl.lean)
	_paint.set_shader_parameter("dark", bowl.dark)
