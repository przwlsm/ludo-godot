class_name PipRow
extends Control
## A row of round pips, `filled` of `total` coloured in ("3 of 5 solves").
## `pop_last()` bounces the newest filled pip. Data in, nothing out.

var total: int
var filled: int
var fill: Color
var track: Color
var _pop := 0.0


func _init(p_total: int, p_filled: int, p_fill := Palette.FOREST, p_track := Palette.CARD_LINE, height := 30.0) -> void:
	total = maxi(1, p_total)
	filled = clampi(p_filled, 0, total)
	fill = p_fill
	track = p_track
	custom_minimum_size = Vector2(total * height * 1.35, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Bounces the last filled pip, after `delay` seconds.
func pop_last(delay := 0.0) -> void:
	if filled == 0 or UiFeedback.reduced_motion():
		return
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_method(_set_pop, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE)


func _set_pop(value: float) -> void:
	_pop = sin(value * PI)
	queue_redraw()


func _draw() -> void:
	var step := size.x / total
	var radius := minf(step, size.y) * 0.36
	for i in total:
		var center := Vector2(step * (i + 0.5), size.y / 2.0)
		var grow := 1.0 + (0.45 * _pop if i == filled - 1 else 0.0)
		Smooth.circle(self, center, radius * grow, fill if i < filled else track)
