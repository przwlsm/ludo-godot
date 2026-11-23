class_name Ribbon
extends Control
## A curved title banner with folded tails (UI kit §2). `unfurl()` swings it
## open from the middle with a small overshoot.

var tone: int
var text: String
var font_size: int


func _init(p_text: String, p_tone := Tones.LEAF, height := 96.0, p_font_size := Fonts.TITLE) -> void:
	text = p_text
	tone = p_tone
	accessibility_name = p_text
	font_size = p_font_size
	custom_minimum_size = Vector2(0, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(func() -> void: pivot_offset = size / 2.0)


func unfurl(delay := 0.0) -> void:
	if UiFeedback.reduced_motion():
		return
	scale = Vector2(0.2, 0.9)
	modulate.a = 0.0
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "modulate:a", 1.0, 0.2).set_delay(delay)
	tween.tween_property(self, "scale", Vector2.ONE, 0.55).set_delay(delay).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var face := Tones.face(tone)
	var lip := Tones.lip(tone)
	var h := size.y
	var tail := h * 0.62
	var band_h := h * 0.78
	var sag := h * 0.08
	# Tails sit lower and behind, with a fold triangle where they meet the band.
	for side: float in [-1.0, 1.0]:
		var edge := size.x / 2.0 + side * (size.x / 2.0 - tail * 0.35)
		var outer := edge + side * tail * 0.35
		var inner := edge - side * tail * 0.9
		var top := h - band_h + sag
		var tail_poly := PackedVector2Array([
			Vector2(inner, top), Vector2(outer, top), Vector2(outer - side * tail * 0.3, top + band_h * 0.5),
			Vector2(outer, top + band_h), Vector2(inner, top + band_h),
		])
		Smooth.polygon(self, tail_poly, lip)
		Smooth.polygon(self, PackedVector2Array([Vector2(inner, top + band_h), Vector2(inner + side * tail * 0.45, top + band_h), Vector2(inner + side * tail * 0.45, top + band_h + h * 0.12)]), lip.darkened(0.3))
	var band := _band(tail * 0.45, size.x - tail * 0.45, 0.0, band_h, sag)
	Smooth.polygon(self, band, face)
	var shine := _band(tail * 0.6, size.x - tail * 0.6, band_h * 0.1, band_h * 0.3, sag)
	Smooth.polygon(self, shine, Color(1, 1, 1, 0.22))
	var font := Fonts.display(700)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var base := Vector2((size.x - w) / 2.0, band_h / 2.0 + sag * 0.6 + font.get_ascent(font_size) * 0.36)
	draw_string_outline(font, base + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(lip, 0.8))
	draw_string(font, base, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Tones.text(tone))


## A band from x0 to x1 whose top and bottom bow down by `sag` in the middle.
func _band(x0: float, x1: float, y0: float, height: float, sag: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := 16
	for i in steps + 1:
		var t := float(i) / steps
		points.append(Vector2(lerpf(x0, x1, t), y0 + sin(t * PI) * sag))
	for i in range(steps, -1, -1):
		var t := float(i) / steps
		points.append(Vector2(lerpf(x0, x1, t), y0 + height + sin(t * PI) * sag))
	return points
