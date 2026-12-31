class_name Swatch
extends Button
## A small disc of a material to pick, with a ring when it is the chosen one.

const WIDE := 56.0

var chosen := false:
	set(value):
		chosen = value
		queue_redraw()

var _body: Color
var _dot: Color


func _init(body: Color, dot: Color, name_for_readers: String) -> void:
	_body = body
	_dot = dot
	accessibility_name = name_for_readers
	custom_minimum_size = Vector2.ONE * WIDE
	flat = true
	focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _draw() -> void:
	var middle := size * 0.5
	if chosen:
		draw_arc(middle, 25.0, 0.0, TAU, 64, Color(1, 1, 1, 0.75), 1.5, true)
	# A lit ball edge: from shade at the foot to light at the head.
	for i in 12:
		var t := i / 11.0
		draw_circle(middle + Vector2(-2.6, -4.6) * t, 19.0 - 11.0 * t, _body.darkened(0.5).lerp(_body.lightened(0.28), t), true, -1.0, true)
	draw_circle(middle, 4.0, _dot, true, -1.0, true)
