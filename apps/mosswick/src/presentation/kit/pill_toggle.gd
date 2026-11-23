class_name PillToggle
extends Button
## The on/off switch from the Figma settings: a pill track that turns leaf
## green and a white knob with a moss leaf that slides across with a little
## overshoot.

var _knob := 0.0


func _init(on: bool, spoken: String) -> void:
	toggle_mode = true
	button_pressed = on
	_knob = 1.0 if on else 0.0
	flat = true
	focus_mode = Control.FOCUS_ACCESSIBILITY
	accessibility_name = spoken
	custom_minimum_size = Vector2(124, 70)
	toggled.connect(_on_toggled)


func _on_toggled(on: bool) -> void:
	UiFeedback.tap()
	if UiFeedback.reduced_motion():
		_knob = 1.0 if on else 0.0
		queue_redraw()
		return
	create_tween().tween_method(func(v: float) -> void:
		_knob = v
		queue_redraw(), _knob, 1.0 if on else 0.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var h := size.y * 0.8
	var track := Rect2(Vector2(0, (size.y - h) / 2.0), Vector2(size.x, h))
	var on_color := Palette.LEAF
	var off_color := Palette.CARD_LINE
	var color := off_color.lerp(on_color, clampf(_knob, 0.0, 1.0))
	Smooth.rounded_rect(self, Rect2(track.position + Vector2(0, 4), track.size), h / 2.0, color.darkened(0.25))
	Smooth.rounded_rect(self, track, h / 2.0, color)
	var r := h * 0.4
	var x := lerpf(track.position.x + h / 2.0, track.end.x - h / 2.0, _knob)
	var center := Vector2(x, track.get_center().y)
	Smooth.circle(self, center + Vector2(0, 3), r, Color(0, 0, 0, 0.15))
	Smooth.circle(self, center, r, Color.WHITE)
	var leaf := r * 1.1
	Glyph.draw(self, "leaf", Rect2(center - Vector2(leaf, leaf) / 2.0, Vector2(leaf, leaf)), Color(Palette.LEAF_DARK, clampf(_knob, 0.0, 1.0)))
