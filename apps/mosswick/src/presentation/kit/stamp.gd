class_name Stamp
extends Control
## A tilted label that slams onto the page ("PERFECT!" in the kit's result
## screen): drops in large, overshoots, and gives a small shake.

var text: String
var color: Color


func _init(p_text: String, p_color := Palette.BERRY, tilt_degrees := -8.0) -> void:
	text = p_text
	color = p_color
	accessibility_name = p_text
	rotation_degrees = tilt_degrees
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := Fonts.display(700)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Fonts.HEADING).x
	custom_minimum_size = Vector2(w + 64, 76)
	resized.connect(func() -> void: pivot_offset = size / 2.0)


func slam(delay := 0.0) -> void:
	if UiFeedback.reduced_motion():
		return
	modulate.a = 0.0
	scale = Vector2(2.2, 2.2)
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(self, "modulate:a", 1.0, 0.05)
	tween.parallel().tween_property(self, "scale", Vector2(0.92, 0.92), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(UiFeedback.haptic.bind("stamp"))
	tween.tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "rotation_degrees", rotation_degrees - 3.0, 0.06)
	tween.tween_property(self, "rotation_degrees", rotation_degrees, 0.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var rect := Rect2(Vector2(0, 6), size - Vector2(0, 6))
	Smooth.rounded_rect(self, rect, 22.0, color.darkened(0.35))
	Smooth.rounded_rect(self, Rect2(Vector2.ZERO, size - Vector2(0, 6)), 22.0, color, 4.0, Color(1, 1, 1, 0.75))
	var font := Fonts.display(700)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, Fonts.HEADING).x
	draw_string(font, Vector2((size.x - w) / 2.0, (size.y - 6) / 2.0 + Fonts.HEADING * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, Fonts.HEADING, Color.WHITE)
