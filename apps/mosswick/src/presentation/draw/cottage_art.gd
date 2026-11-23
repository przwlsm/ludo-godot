class_name CottageArt
extends Control
## A little storybook cottage drawn in code, as a stand-in until the painted
## buildings arrive: walls, a roof in the chosen style colour, a glowing
## window, and moss that covers it while `overgrown` is high (1 = swallowed).

var roof := Color("#B5653D")
var overgrown := 0.0:
	set(value):
		overgrown = clampf(value, 0.0, 1.0)
		queue_redraw()


func _init(p_roof := Color("#B5653D"), p_overgrown := 0.0) -> void:
	roof = p_roof
	overgrown = p_overgrown
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(220, 180)


func _draw() -> void:
	var s := minf(size.x, size.y * 1.2)
	var o := Vector2((size.x - s) / 2.0, size.y - s * 0.82)
	var p := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	var dull := overgrown * 0.55
	# Ground, walls, door and window.
	Smooth.ellipse(self, p.call(0.5, 0.8), Vector2(0.48, 0.05) * s, Color("#7FA65A").darkened(dull * 0.4))
	Smooth.rounded_rect(self, Rect2(p.call(0.18, 0.4), Vector2(0.64, 0.4) * s), s * 0.03, Color("#F3E2C7").lerp(Color("#9C9583"), dull))
	Smooth.rounded_rect(self, Rect2(p.call(0.43, 0.56), Vector2(0.14, 0.24) * s), s * 0.06, Color("#8E5230").darkened(dull * 0.5))
	var lit := Color("#FFD27A").lerp(Color("#5B5A55"), overgrown)
	Smooth.rounded_rect(self, Rect2(p.call(0.24, 0.5), Vector2(0.13, 0.12) * s), s * 0.03, lit)
	Smooth.rounded_rect(self, Rect2(p.call(0.63, 0.5), Vector2(0.13, 0.12) * s), s * 0.03, lit)
	# Chimney and roof.
	Smooth.rounded_rect(self, Rect2(p.call(0.66, 0.14), Vector2(0.08, 0.16) * s), s * 0.02, Color("#9A6A45").darkened(dull * 0.4))
	Smooth.polygon(self, PackedVector2Array([p.call(0.1, 0.44), p.call(0.5, 0.12), p.call(0.9, 0.44)]), roof.lerp(Color("#6E6A5E"), dull))
	Smooth.polygon(self, PackedVector2Array([p.call(0.14, 0.44), p.call(0.5, 0.16), p.call(0.86, 0.44), p.call(0.82, 0.47), p.call(0.18, 0.47)]), Color(roof.darkened(0.25), 0.5 * (1.0 - dull)))
	if overgrown <= 0.0:
		Smooth.circle(self, p.call(0.7, 0.08), s * 0.03, Color(1, 1, 1, 0.6))
		return
	# Moss: soft green clumps over roof and walls, more as overgrown grows.
	var clumps := [[0.22, 0.4], [0.36, 0.3], [0.5, 0.2], [0.64, 0.3], [0.78, 0.4], [0.2, 0.62], [0.8, 0.66], [0.32, 0.76], [0.68, 0.76], [0.5, 0.42]]
	for i in clumps.size():
		var share := float(i + 1) / clumps.size()
		if share > overgrown + 0.05:
			break
		var at: Array = clumps[i]
		Smooth.circle(self, p.call(at[0], at[1]), s * (0.07 + 0.02 * (i % 3)), Color("#5E8C3E", 0.92))
		Smooth.circle(self, p.call(at[0] - 0.02, at[1] - 0.02), s * 0.035, Color("#86B35A", 0.9))
