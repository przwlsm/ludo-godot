class_name SandView
extends ToyView

const UNIT := 0.05  # m

var _field := SandField.new()
var _begun := false


func _init() -> void:
	super(preload("res://src/presentation/sand/sand.gdshader"), preload("res://src/presentation/sand/sand_card.gdshader"), UNIT)
	add_child(_field)
	_paint.set_shader_parameter("surface_of_sand", _field.texture())
	_paint.set_shader_parameter("wood_grain", preload("res://assets/tray/wood.png"))
	_paint.set_shader_parameter("grains", preload("res://assets/sand/grains.png"))


func wear(data: Dictionary) -> void:
	var look := SandLook.from_dict(data)
	_colour("body", look.body)
	_colour("dark_grain", look.dark)
	_colour("glow", look.glow)
	_colour("wood", look.wood)


func show_toy(toy: RefCounted, _seconds: float) -> void:
	var sand := toy as SandToy
	if not _begun:
		_begun = true
		_field.begin(sand.print_of_sand as Image)
	_field.move(sand)
	_paint.set_shader_parameter("bed", sand.spec.half / unit)
	_paint.set_shader_parameter("tilt", sand.lean)
	_paint.set_shader_parameter("dark", sand.dark)


func leave(toy: RefCounted) -> void:
	(toy as SandToy).print_of_sand = _field.print_now()
