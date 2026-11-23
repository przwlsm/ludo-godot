class_name TextField
extends VBoxContainer
## A labelled text input in the kit's look: a small caps label, then a cream
## rounded field that rings green while focused. Opens the right phone
## keyboard (email, password, number) and hides passwords.

enum Kind { TEXT, EMAIL, PASSWORD, CODE }

signal submitted(text: String)

var input: LineEdit
var text: String:
	get:
		return input.text
	set(value):
		input.text = value


func _init(caption: String, kind := Kind.TEXT, placeholder := "", max_length := 64) -> void:
	add_theme_constant_override("separation", 8)
	var label := UiTheme.label(caption.to_upper(), Fonts.TINY, Palette.INK_SOFT, false, 800)
	label.add_theme_font_override("font", Fonts.caps(800, 2))
	add_child(label)
	input = LineEdit.new()
	input.placeholder_text = placeholder
	input.max_length = max_length
	input.accessibility_name = caption
	input.custom_minimum_size.y = 96
	input.add_theme_font_override("font", Fonts.body(600))
	input.add_theme_font_size_override("font_size", Fonts.BODY)
	input.add_theme_color_override("font_color", Palette.INK)
	input.add_theme_color_override("font_placeholder_color", Palette.INK_FAINT)
	input.add_theme_color_override("caret_color", Palette.FOREST)
	input.add_theme_color_override("selection_color", Color(Palette.GLOW, 0.5))
	input.add_theme_stylebox_override("normal", _box(Palette.CARD_LINE))
	input.add_theme_stylebox_override("focus", _box(Palette.FOREST))
	input.add_theme_stylebox_override("read_only", _box(Palette.CARD_LINE))
	match kind:
		Kind.EMAIL:
			input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
		Kind.PASSWORD:
			input.secret = true
			input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_PASSWORD
		Kind.CODE:
			input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	input.text_submitted.connect(func(value: String) -> void: submitted.emit(value))
	add_child(input)


func _box(border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.CARD
	box.border_color = border
	box.set_border_width_all(3)
	box.set_corner_radius_all(28)
	box.content_margin_left = 28
	box.content_margin_right = 28
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	box.anti_aliasing = true
	return box
