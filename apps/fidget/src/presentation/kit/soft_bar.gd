class_name SoftBar
extends Control
## A thin line that fills with warm light.

var share := 0.0:
	set(value):
		if share != value:
			share = value
			queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var half := size.y * 0.5
	_line(size.x, Color(1, 1, 1, 0.13), half)
	if share > 0.0:
		_line(maxf(size.y, size.x * share), ToyTheme.WARM, half)


func _line(wide: float, colour: Color, half: float) -> void:
	draw_circle(Vector2(half, half), half, colour, true, -1.0, true)
	draw_circle(Vector2(wide - half, half), half, colour, true, -1.0, true)
	draw_rect(Rect2(half, 0.0, wide - size.y, size.y), colour)
