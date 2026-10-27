class_name SmoothBar
extends Control
## A rounded progress bar with a glossy fill that eases to new values.

var value := 0.0:
	set(v):
		value = clampf(v, 0.0, 1.0)
		queue_redraw()
var fill := Palette.GOLD
var track := Palette.SURFACE_HIGH


func _init(p_value := 0.0, p_fill := Palette.GOLD, height := 20.0, p_track := Palette.SURFACE_HIGH) -> void:
	value = p_value
	fill = p_fill
	track = p_track
	custom_minimum_size = Vector2(0, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func animate_to(target: float, seconds := 0.8, delay := 0.0) -> Tween:
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_property(self, "value", clampf(target, 0.0, 1.0), seconds).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return tween


func _draw() -> void:
	var radius := size.y / 2.0
	Smooth.rounded_rect(self, Rect2(Vector2.ZERO, size), radius, track)
	if value <= 0.0:
		return
	var width := maxf(size.y, size.x * value)
	var bar := Rect2(Vector2.ZERO, Vector2(width, size.y))
	Smooth.rounded_rect(self, bar, radius, fill.darkened(0.12))
	Smooth.rounded_rect(self, Rect2(bar.position, Vector2(width, size.y * 0.78)), radius, fill)
	Smooth.rounded_rect(
		self, Rect2(Vector2(radius * 0.6, size.y * 0.16), Vector2(maxf(0.0, width - radius * 1.2), size.y * 0.22)),
		size.y * 0.11, Color(1, 1, 1, 0.25),
	)
