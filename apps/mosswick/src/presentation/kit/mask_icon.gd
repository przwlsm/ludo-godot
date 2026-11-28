class_name MaskIcon
extends Control
## A small picture of a board's outline: one rounded square per cell that is
## on, from a mask (1 on, 0 off) of `n`×`n`. Data in, nothing out.

var mask: PackedByteArray
var n: int
var colour: Color


func _init(p_mask: PackedByteArray, p_n: int, p_colour := Palette.FOREST, side := 96.0) -> void:
	mask = p_mask
	n = maxi(1, p_n)
	colour = p_colour
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var cell := minf(size.x, size.y) / n
	var gap := maxf(1.0, cell * 0.12)
	for i in mini(mask.size(), n * n):
		if mask[i] == 1:
			var at := Vector2(i % n, i / n) * cell
			Smooth.rounded_rect(self, Rect2(at + Vector2(gap, gap) / 2.0, Vector2(cell - gap, cell - gap)), cell * 0.22, colour)
