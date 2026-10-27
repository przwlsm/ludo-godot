class_name HallStrip
extends Control
## The eight halls as a row of medallions, each in its hall's colour with a
## throne and its short name, a gold crown on the ones won. A ring slides to
## the hall in view; tap a medallion to go to it.

signal picked(index: int)

const TAP_SLOP := 16.0

var _states: Array
var _marker := 0.0
var _press := Vector2.ZERO
var _tween: Tween


## `states` holds each hall's state in order: "won", "open" or "locked".
func _init(states: Array) -> void:
	_states = states
	custom_minimum_size = Vector2(0, 104)
	mouse_filter = Control.MOUSE_FILTER_PASS


func select(index: int) -> void:
	if _tween != null:
		_tween.kill()
	if App.preferences.get_flag("reduced_motion"):
		_marker = index
		queue_redraw()
		return
	_tween = create_tween()
	_tween.tween_method(func(value: float) -> void:
		_marker = value
		queue_redraw()
	, _marker, float(index), 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _center(i: int) -> Vector2:
	var step := size.x / _states.size()
	return Vector2(step * (i + 0.5), 38)


func _draw() -> void:
	var count := _states.size()
	var font := UiTheme.caps_font()
	var selected := roundi(_marker)
	for i in count:
		var hall: Dictionary = Cups.HALLS[i]
		var c := _center(i)
		var top := ThroneStyles.color(hall.id, "top")
		Smooth.circle(self, c + Vector2(0, 3), 29, top.darkened(0.45))
		Smooth.circle(self, c, 29, top)
		Smooth.circle(self, c - Vector2(0, 10), 16, Color(1, 1, 1, 0.12))
		Smooth.ring(self, c, 27.5, 2.0, Color(ThroneStyles.color(hall.id, "accent"), 0.8))
		Icon.paint(self, "throne", Rect2(c - Vector2(15, 15), Vector2(30, 30)), Color.WHITE)
		if _states[i] == "won":
			var badge := c + Vector2(21, -21)
			Smooth.circle(self, badge, 12, Palette.GOLD)
			Icon.paint(self, "crown", Rect2(badge - Vector2(8, 8), Vector2(16, 16)), Palette.ON_GOLD)
		var name := Kit.hall_short(hall).to_upper()
		var width := font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		draw_string(font, Vector2(c.x - width / 2.0, 94), name, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Palette.TEXT if i == selected else Palette.SUBTLE)
	# The ring on the hall in view, sliding between medallions.
	var a := _center(floori(_marker))
	var b := _center(mini(count - 1, floori(_marker) + 1))
	Smooth.ring(self, a.lerp(b, _marker - floorf(_marker)), 36, 4.0, Palette.GOLD)


func _gui_input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if tap == null or tap.button_index != MOUSE_BUTTON_LEFT:
		return
	if tap.pressed:
		_press = tap.position
	elif tap.position.distance_to(_press) < TAP_SLOP:
		var index := clampi(int(tap.position.x / (size.x / _states.size())), 0, _states.size() - 1)
		App.feedback.tap()
		picked.emit(index)
