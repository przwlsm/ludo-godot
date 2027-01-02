class_name DayFlower
extends Control
## A small flower: a bud that waits, or open and glowing.

const PETALS := 8

var colour := Color.WHITE:
	set(value):
		colour = value
		queue_redraw()
## 0 a bud, 1 open.
var open := 0.0:
	set(value):
		if open != value:
			open = value
			queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var reach := minf(size.x, size.y) * 0.5
	var middle := size * 0.5
	for i in 7:
		draw_circle(middle, reach * (1.5 - i * 0.17), Color(colour, 0.018 + 0.030 * open), true, -1.0, true)
	for row in 2:
		for i in PETALS:
			var turn := TAU * (i + row * 0.5) / PETALS - PI * 0.5
			var long := reach * lerpf(0.46, 0.96 - row * 0.26, open)
			var wide := reach * lerpf(0.13, 0.20, open)
			_petal(middle, turn, long, wide, colour.darkened(0.42 - 0.24 * row).lerp(colour.lightened(0.12 * row), open))
	draw_circle(middle, reach * lerpf(0.10, 0.17, open), Color("ffd98a").lerp(colour, 0.6 * (1.0 - open)), true, -1.0, true)


func _petal(from: Vector2, turn: float, long: float, wide: float, paint: Color) -> void:
	const STEPS := 9
	var edge := PackedVector2Array()
	var paints := PackedColorArray()
	for side: float in [1.0, -1.0]:
		for i in STEPS:
			var t := i / float(STEPS - 1) if side > 0.0 else 1.0 - (i + 1) / float(STEPS + 1)
			var across := sin(PI * pow(t, 1.25)) * wide * side
			edge.append(from + Vector2(t * long, across).rotated(turn))
			paints.append(paint.darkened(0.35 * (1.0 - t)))
	draw_polygon(edge, paints)
