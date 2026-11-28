class_name StarRow
extends Control
## Three stars in a row, earned ones gold. `reveal()` pops the earned ones in
## one after another, each with a click you feel; stars earned before this
## time are already lit and don't pop.

const GOLD := Color("#F2B33D")
const GOLD_DARK := Color("#C98A1E")
const EMPTY := Color(0.45, 0.3, 0.2, 0.18)

var _count := 0
var _already := 0
var _shown: PackedFloat32Array = [0.0, 0.0, 0.0]


## `count` stars earned, `already` of them lit from the start.
func _init(count: int, already := 0, star_size := 64.0) -> void:
	_count = clampi(count, 0, 3)
	_already = clampi(already, 0, _count)
	custom_minimum_size = Vector2(star_size * 3.6, star_size * 1.1)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in _already:
		_shown[i] = 1.0
	accessibility_name = "%d of 3 stars" % _count


## Pops in the newly earned stars after `delay` seconds.
func reveal(delay := 0.0) -> void:
	if UiFeedback.reduced_motion():
		for i in _count:
			_shown[i] = 1.0
		queue_redraw()
		return
	var tween := create_tween()
	tween.tween_interval(delay)
	for i in range(_already, _count):
		tween.tween_callback(UiFeedback.haptic.bind("star"))
		tween.tween_method(_grow.bind(i), 0.0, 1.0, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _grow(value: float, i: int) -> void:
	_shown[i] = value
	queue_redraw()


func _draw() -> void:
	var s := size.y / 1.1
	for i in 3:
		var center := Vector2(size.x / 2.0 + (i - 1) * s * 1.2, size.y / 2.0 + (-s * 0.08 if i == 1 else s * 0.04))
		var radius := s * (0.5 if i == 1 else 0.44)
		Smooth.polygon(self, Smooth.star(center, radius), EMPTY)
		var grown := _shown[i]
		if grown > 0.01:
			Smooth.polygon(self, Smooth.star(center + Vector2(0, s * 0.05), radius * grown), GOLD_DARK)
			Smooth.polygon(self, Smooth.star(center, radius * grown), GOLD)
			Smooth.circle(self, center + Vector2(-radius * 0.2, -radius * 0.25) * grown, radius * 0.14 * grown, Color(1, 1, 1, 0.55))
