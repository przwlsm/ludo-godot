class_name BubbleView
extends ToyView

const UNIT := 0.05  # m


func _init() -> void:
	super(preload("res://src/presentation/bubbles/bubbles.gdshader"), preload("res://src/presentation/bubbles/bubbles_card.gdshader"), UNIT)


func wear(data: Dictionary) -> void:
	var look := BubbleLook.from_dict(data)
	for part: String in ["body", "middle", "low", "glow"]:
		_colour(part, look.get(part))
	for part: String in ["clear", "gloss", "shines"]:
		_paint.set_shader_parameter(part, look.get(part))


func show_toy(toy: RefCounted, _seconds: float) -> void:
	var sheet := toy as BubbleToy
	var spec := sheet.spec
	var depths := PackedFloat32Array()
	var dents := PackedVector2Array()
	for i in BubbleSpec.COUNT:
		depths.append(clampf(sheet.state.depth[i] / (spec.high * 2.0), -0.05, 1.05))
		dents.append(sheet.dents.get(i, Vector2.ZERO) / unit)
	_paint.set_shader_parameter("depths", depths)
	_paint.set_shader_parameter("dents", dents)
	_paint.set_shader_parameter("pitch", spec.pitch / unit)
	_paint.set_shader_parameter("dome", Vector3(spec.radius, spec.high, spec.ball()) / unit)
	_paint.set_shader_parameter("ridge", sqrt(spec.wall * spec.ball()) * 0.45 / unit)
	_paint.set_shader_parameter("sheet", spec.half() / unit)
	_paint.set_shader_parameter("turn", sheet.state.turn)
	_paint.set_shader_parameter("tilt", sheet.lean)
	_paint.set_shader_parameter("dark", sheet.dark)
