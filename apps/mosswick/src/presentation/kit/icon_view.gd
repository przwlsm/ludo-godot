class_name IconView
extends Control
## One Glyph icon as a Control, for laying icons out in containers.

var icon_name: String
var color: Color


func _init(p_icon: String, p_color: Color, side := 36.0) -> void:
	icon_name = p_icon
	color = p_color
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


func set_color(value: Color) -> void:
	color = value
	queue_redraw()


func _draw() -> void:
	Glyph.draw(self, icon_name, Rect2(Vector2.ZERO, size), color)
