class_name StackedTitle
extends Control
## A game wordmark built from stacked copies of the same text, back to front,
## each with its own colour and drop (the Figma title: a terracotta shadow, a
## deep moss bevel, then cream lettering on top).

var text: String
var font_size: int
var layers: Array  # [[Vector2 offset, Color], ...] back to front


func _init(p_text: String, p_font_size: int, p_layers: Array) -> void:
	text = p_text
	font_size = p_font_size
	layers = p_layers
	accessibility_name = p_text
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var font := Fonts.display(700)
	var deepest := 0.0
	for layer: Array in layers:
		deepest = maxf(deepest, (layer[0] as Vector2).y)
	custom_minimum_size = Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x, font.get_height(font_size) + deepest)
	resized.connect(func() -> void: pivot_offset = size / 2.0)


func _draw() -> void:
	var font := Fonts.display(700)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var base := Vector2((size.x - w) / 2.0, font.get_ascent(font_size))
	for layer: Array in layers:
		draw_string(font, base + layer[0], text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, layer[1])
