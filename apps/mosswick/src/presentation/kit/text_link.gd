class_name TextLink
extends Button
## A quiet text button in the kit's green: "Forgot your password?", "Paste".
## Taps give feedback through the UiFeedback port.


func _init(text_value: String, on_press: Callable, color := Palette.FOREST, font_size := Fonts.SMALL) -> void:
	flat = true
	text = text_value
	focus_mode = Control.FOCUS_ACCESSIBILITY
	add_theme_font_override("font", Fonts.body(800))
	add_theme_font_size_override("font_size", font_size)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		add_theme_color_override(state, color)
	custom_minimum_size.y = 64
	pressed.connect(UiFeedback.tap)
	pressed.connect(on_press)
