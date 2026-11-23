class_name Meter
extends Control
## A rounded progress bar (district progress, chapter stars). The fill grows
## smoothly to a new value.

var fill_color: Color
var track_color: Color
var _ratio := 0.0


func _init(ratio := 0.0, p_fill := Palette.FOREST, p_track := Palette.CARD_LINE, height := 14.0) -> void:
	fill_color = p_fill
	track_color = p_track
	_ratio = clampf(ratio, 0.0, 1.0)
	custom_minimum_size = Vector2(0, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_ratio(ratio: float) -> void:
	var target := clampf(ratio, 0.0, 1.0)
	if UiFeedback.reduced_motion():
		_ratio = target
		queue_redraw()
		return
	create_tween().tween_method(func(v: float) -> void:
		_ratio = v
		queue_redraw(), _ratio, target, 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var r := size.y / 2.0
	Smooth.rounded_rect(self, Rect2(Vector2.ZERO, size), r, track_color)
	if _ratio <= 0.0:
		return
	var w := maxf(size.y, size.x * _ratio)
	Smooth.rounded_rect(self, Rect2(Vector2.ZERO, Vector2(w, size.y)), r, fill_color)
	Smooth.rounded_rect(self, Rect2(Vector2(r * 0.6, size.y * 0.18), Vector2(maxf(0.0, w - r * 1.2), size.y * 0.24)), size.y * 0.12, Color(1, 1, 1, 0.25))
