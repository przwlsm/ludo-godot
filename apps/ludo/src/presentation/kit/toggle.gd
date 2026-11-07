class_name Toggle
extends Control
## A sliding switch: green in an ink outline when on, a muted track when off,
## the knob gliding between them.

signal toggled(on: bool)

var on := false
var _knob := 0.0


func _init(initial := false) -> void:
	on = initial
	_knob = 1.0 if on else 0.0
	custom_minimum_size = Vector2(84, 48)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_on(value: bool) -> void:
	on = value
	_knob = 1.0 if on else 0.0
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if tap == null or tap.pressed or tap.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	flip()


## Switches over with the knob gliding across, as if tapped (e.g. when the
## whole row it sits in is tapped).
func flip() -> void:
	on = not on
	UiFeedback.tap()
	create_tween().tween_method(func(v: float) -> void:
		_knob = v
		queue_redraw()
	, _knob, 1.0 if on else 0.0, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	toggled.emit(on)


func _draw() -> void:
	var s := size
	Smooth.rounded_rect(self, Rect2(Vector2.ZERO, s), s.y / 2.0, Palette.TRACK.lerp(Palette.GREEN_FILL, _knob), 1.5, UiTheme.GLASS_EDGE)
	var radius := s.y / 2.0 - 5.0
	var x := lerpf(s.y / 2.0, s.x - s.y / 2.0, _knob)
	Textures.draw_at(self, Textures.soft(), Vector2(x, s.y / 2.0 + 2), radius * 1.2, Color(0, 0, 0, 0.18))
	Textures.draw_at(self, Textures.disc(), Vector2(x, s.y / 2.0), radius, Color.WHITE)
