class_name ToyView
extends ColorRect
## Draws a toy and the table under it with one shader. Fills whatever rectangle
## it is given; the same picture serves the toy's screen, its well on the home
## page and the splash.

## The eye joins what it sees over about this long, even at 120 frames a second.
const EYE := 1.0 / 60.0

## Metres in one unit of the shader.
var unit := 0.1
var _paint := ShaderMaterial.new()
var _whole: Shader
var _card: Shader


func _init(whole: Shader, card: Shader, metres: float) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_whole = whole
	_card = card
	unit = metres
	_paint.shader = whole
	material = _paint


## In a well with corners this round; 0 for see-through edges without a well.
func as_card(corner: float) -> void:
	_paint.shader = _card
	_paint.set_shader_parameter("well", corner)


func place(centre: Vector2, units_per_metre: float, pixels_per_unit: float) -> void:
	var half := maxf(1.0, units_per_metre * unit)
	_paint.set_shader_parameter("area", size)
	_paint.set_shader_parameter("centre", centre)
	_paint.set_shader_parameter("half_size", half)
	_paint.set_shader_parameter("pixel_size", 1.2 / (half * pixels_per_unit))


## Colours and shine, from the "look" part of a material's data.
func wear(_look: Dictionary) -> void:
	pass


func show_toy(_toy: RefCounted, _seconds: float) -> void:
	pass


## Its screen closes: anything only the picture knows is given back to the toy.
func leave(_toy: RefCounted) -> void:
	pass


## How long this frame is seen for.
static func shown_for(seconds: float) -> float:
	return clampf(seconds, EYE, 1.0 / 30.0)


## The shader works in real light, not in screen colours.
func _colour(key: String, value: Color) -> void:
	_paint.set_shader_parameter(key, value.srgb_to_linear())
