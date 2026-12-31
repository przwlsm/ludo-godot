class_name FerroView
extends ToyView

const UNIT := 0.05  # m

var _field := FerroField.new()


func _init() -> void:
	super(preload("res://src/presentation/ferro/ferro.gdshader"), preload("res://src/presentation/ferro/ferro_card.gdshader"), UNIT)
	add_child(_field)
	_paint.set_shader_parameter("heights", _field.get_texture())
	_paint.set_shader_parameter("heights_soft", _field.get_texture())


func as_card(corner: float) -> void:
	super(corner)
	_field.be_small()


func wear(data: Dictionary) -> void:
	var look := FerroLook.from_dict(data)
	for part: String in ["body", "thin", "dish", "glow"]:
		_colour(part, look.get(part))
	_paint.set_shader_parameter("metal", look.metal)
	_paint.set_shader_parameter("lamp", look.lamp)


func show_toy(toy: RefCounted, _seconds: float) -> void:
	var ferro := toy as FerroToy
	_field.show_state(ferro.state, ferro.spec)
	_paint.set_shader_parameter("highest", minf(_field.highest * 0.001 / unit, 0.235))
	_paint.set_shader_parameter("bed", ferro.spec.half / unit)
	_paint.set_shader_parameter("corner", ferro.spec.corner / unit)
	_paint.set_shader_parameter("tilt", ferro.lean)
	_paint.set_shader_parameter("dark", ferro.dark)
