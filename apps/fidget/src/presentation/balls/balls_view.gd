class_name BallsView
extends ToyView

const UNIT := 0.05  # m


func _init() -> void:
	super(preload("res://src/presentation/balls/balls.gdshader"), preload("res://src/presentation/balls/balls_card.gdshader"), UNIT)
	_paint.set_shader_parameter("wood_grain", preload("res://assets/tray/wood.png"))


func wear(data: Dictionary) -> void:
	var look := BallsLook.from_dict(data)
	for part: String in ["body", "glow", "wood"]:
		_colour(part, look.get(part))
	_paint.set_shader_parameter("metal", look.metal)
	_paint.set_shader_parameter("clear", look.clear)


func show_toy(toy: RefCounted, _seconds: float) -> void:
	var tray := toy as BallsToy
	var places := PackedVector2Array()
	var turns := PackedVector4Array()
	for i in BallsSpec.COUNT:
		places.append(tray.state.place[i] / unit)
		var turn := tray.state.turn[i]
		turns.append(Vector4(turn.x, turn.y, turn.z, turn.w))
	_paint.set_shader_parameter("places", places)
	_paint.set_shader_parameter("turns", turns)
	_paint.set_shader_parameter("bed", tray.spec.half / unit)
	_paint.set_shader_parameter("ball", tray.spec.radius / unit)
	_paint.set_shader_parameter("tilt", tray.lean)
	_paint.set_shader_parameter("dark", tray.dark)
