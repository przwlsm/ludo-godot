class_name FilterPills
extends HBoxContainer
## A row of small filter pills, one chosen ("All · Bronze · Silver · Gold ·
## Celestial"), each with an optional colour dot. Data in; the chosen index
## goes out through `changed`.

signal changed(index: int)

var selected := 0
var _pills: Array[Button] = []
var _dots: Array = []


## `dots`: one colour per pill (alpha 0 for none).
func _init(names: PackedStringArray, dots: Array = []) -> void:
	add_theme_constant_override("separation", 8)
	for i in names.size():
		var pill := Button.new()
		pill.text = names[i]
		pill.focus_mode = Control.FOCUS_ACCESSIBILITY
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pill.custom_minimum_size = Vector2(0, 56)
		pill.add_theme_font_override("font", Fonts.body(800))
		pill.add_theme_font_size_override("font_size", Fonts.TINY - 2)
		pill.pressed.connect(_choose.bind(i))
		pill.pressed.connect(UiFeedback.tap)
		add_child(pill)
		_pills.append(pill)
		_dots.append(dots[i] if i < dots.size() else Color(0, 0, 0, 0))
	_paint()


func _choose(index: int) -> void:
	if index == selected:
		return
	selected = index
	_paint()
	changed.emit(index)


func _paint() -> void:
	for i in _pills.size():
		var on := i == selected
		var box := Card.pill(Palette.WOOD if on else Palette.CARD, 10, 4)
		box.set_border_width_all(2)
		box.border_color = Palette.WOOD if on else Palette.CARD_LINE
		for state in ["normal", "hover", "pressed", "focus", "hover_pressed"]:
			_pills[i].add_theme_stylebox_override(state, box)
		var ink := Palette.INK_ON_DARK if on else Palette.INK_SOFT
		for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
			_pills[i].add_theme_color_override(state, ink)
		var dot: Color = _dots[i]
		_pills[i].icon = _dot_texture(dot) if dot.a > 0.0 else null
		_pills[i].accessibility_name = _pills[i].text + (", chosen" if on else "")


static func _dot_texture(colour: Color) -> Texture2D:
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(8, 8))
			image.set_pixel(x, y, Color(colour, clampf(7.5 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(image)
