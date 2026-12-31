class_name IconButton
extends Button
## A small line icon in a corner of the screen. Holding it is a second,
## hidden action.

signal held

enum Icon { HOME, SETTINGS }

const HOLD := 1.5
const INK := Color(1, 1, 1, 0.78)

var _icon: Icon
var _down_for := -1.0


func _init(icon: Icon, name_for_readers: String) -> void:
	_icon = icon
	flat = true
	focus_mode = Control.FOCUS_NONE
	accessibility_name = name_for_readers
	custom_minimum_size = Vector2.ONE * 48.0
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button_down.connect(func() -> void: _down_for = 0.0)
	button_up.connect(func() -> void: _down_for = -1.0)


func _process(delta: float) -> void:
	if _down_for >= 0.0:
		_down_for += delta
		if _down_for > HOLD:
			_down_for = -1.0
			held.emit()


func _draw() -> void:
	var middle := size * 0.5
	match _icon:
		Icon.HOME:  # the case with its wells
			for x in 2:
				for y in 2:
					draw_circle(middle + Vector2(x * 12.0 - 6.0, y * 12.0 - 6.0), 4.0, INK, false, 1.6, true)
		Icon.SETTINGS:  # three sliders
			for i in 3:
				var left := middle + Vector2(-10.0, i * 7.0 - 7.0)
				draw_line(left, left + Vector2(20.0, 0.0), INK, 1.6, true)
				draw_circle(left + Vector2([14.0, 6.0, 12.0][i], 0.0), 2.8, Color.WHITE, true, -1.0, true)
