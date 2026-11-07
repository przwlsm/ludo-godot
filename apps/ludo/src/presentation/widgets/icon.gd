class_name Icon
extends Control
## A vector icon drawn in code, so it stays crisp at any size and needs no image
## files. Icon.paint() also draws one straight onto any other Control.

const DEFAULT_COLORS := {
	"coin": Palette.GOLD,
	"gem": Palette.GEM,
	"crown": Palette.GOLD,
	"trophy": Palette.GOLD,
	"star": Palette.GOLD,
	"gift": Color("#f472b6"),
	"check": Palette.GREEN_FILL,
}

@export var kind := "star":
	set(value):
		kind = value
		queue_redraw()
@export var color := Color.TRANSPARENT:
	set(value):
		color = value
		queue_redraw()


func _init(p_kind := "star", p_size := 40.0, p_color := Color.TRANSPARENT) -> void:
	kind = p_kind
	color = p_color
	custom_minimum_size = Vector2(p_size, p_size)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var side := minf(size.x, size.y)
	paint(self, kind, Rect2((size - Vector2(side, side)) / 2.0, Vector2(side, side)), color)


static func paint(ci: CanvasItem, kind: String, rect: Rect2, tint := Color.TRANSPARENT) -> void:
	var c: Color = tint if tint.a > 0.0 else DEFAULT_COLORS.get(kind, Palette.TEXT)
	# A tinted icon is one colour (tab bars, tiles); untinted ones keep their accents.
	var mono := tint.a > 0.0
	# Cut-outs (pips, eyes, windows) are white; a faint wallpaper tint skips them.
	var hole := Color.WHITE if tint.a == 0.0 or tint.a > 0.5 else Color(0, 0, 0, 0)
	if tint.a > 0.5 and tint.get_luminance() > 0.6:
		hole = Color(0.08, 0.1, 0.2)
	var s := rect.size.x
	var o := rect.position
	var p := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	match kind:
		"coin":
			Smooth.circle(ci, p.call(0.5, 0.54), s * 0.44, c.darkened(0.3))
			Smooth.circle(ci, p.call(0.5, 0.48), s * 0.44, c)
			Smooth.ring(ci, p.call(0.5, 0.48), s * 0.31, s * 0.05, c.darkened(0.18))
			Smooth.polygon(ci, Smooth.star(p.call(0.5, 0.48), s * 0.17), c.lightened(0.45))
		"gem":
			var outline := PackedVector2Array([p.call(0.24, 0.16), p.call(0.76, 0.16), p.call(0.95, 0.4), p.call(0.5, 0.92), p.call(0.05, 0.4)])
			Smooth.polygon(ci, outline, c.darkened(0.2))
			Smooth.polygon(ci, PackedVector2Array([p.call(0.24, 0.16), p.call(0.76, 0.16), p.call(0.95, 0.4), p.call(0.05, 0.4)]), c)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.32, 0.4), p.call(0.68, 0.4), p.call(0.5, 0.86)]), c.lightened(0.25))
			Smooth.polygon(ci, PackedVector2Array([p.call(0.3, 0.2), p.call(0.5, 0.2), p.call(0.4, 0.36)]), Color(1, 1, 1, 0.55))
		"crown":
			var crown := PackedVector2Array([p.call(0.1, 0.78), p.call(0.06, 0.3), p.call(0.3, 0.52), p.call(0.5, 0.18), p.call(0.7, 0.52), p.call(0.94, 0.3), p.call(0.9, 0.78)])
			Smooth.polygon(ci, crown, c)
			Smooth.rounded_rect(ci, Rect2(p.call(0.1, 0.74), Vector2(0.8, 0.14) * s), s * 0.05, c.darkened(0.2))
			for tip in [p.call(0.06, 0.28), p.call(0.5, 0.15), p.call(0.94, 0.28)]:
				Smooth.circle(ci, tip, s * 0.065, c.lightened(0.3))
			Smooth.circle(ci, p.call(0.5, 0.6), s * 0.07, c.lightened(0.6) if mono else Color("#e11d48"))
		"trophy":
			Smooth.ring(ci, p.call(0.2, 0.36), s * 0.13, s * 0.06, c.darkened(0.1))
			Smooth.ring(ci, p.call(0.8, 0.36), s * 0.13, s * 0.06, c.darkened(0.1))
			Smooth.polygon(ci, PackedVector2Array([p.call(0.22, 0.14), p.call(0.78, 0.14), p.call(0.72, 0.46), p.call(0.5, 0.62), p.call(0.28, 0.46)]), c)
			Smooth.rounded_rect(ci, Rect2(p.call(0.44, 0.58), Vector2(0.12, 0.18) * s), s * 0.03, c.darkened(0.15))
			Smooth.rounded_rect(ci, Rect2(p.call(0.26, 0.74), Vector2(0.48, 0.14) * s), s * 0.05, c.darkened(0.25))
			Smooth.polygon(ci, PackedVector2Array([p.call(0.3, 0.18), p.call(0.4, 0.18), p.call(0.38, 0.4)]), Color(1, 1, 1, 0.45))
		"star":
			Smooth.polygon(ci, Smooth.star(p.call(0.5, 0.54), s * 0.46, 0.46), c)
		"lock":
			Smooth.ring(ci, p.call(0.5, 0.4), s * 0.19, s * 0.09, c)
			Smooth.rounded_rect(ci, Rect2(p.call(0.18, 0.42), Vector2(0.64, 0.5) * s), s * 0.12, c)
			Smooth.circle(ci, p.call(0.5, 0.63), s * 0.07, c.darkened(0.55))
		"check":
			Smooth.line(ci, PackedVector2Array([p.call(0.2, 0.52), p.call(0.42, 0.74), p.call(0.82, 0.28)]), c, s * 0.14)
		"close":
			Smooth.line(ci, PackedVector2Array([p.call(0.25, 0.25), p.call(0.75, 0.75)]), c, s * 0.12)
			Smooth.line(ci, PackedVector2Array([p.call(0.75, 0.25), p.call(0.25, 0.75)]), c, s * 0.12)
		"back":
			Smooth.line(ci, PackedVector2Array([p.call(0.62, 0.2), p.call(0.32, 0.5), p.call(0.62, 0.8)]), c, s * 0.13)
		"next":
			Smooth.line(ci, PackedVector2Array([p.call(0.38, 0.2), p.call(0.68, 0.5), p.call(0.38, 0.8)]), c, s * 0.13)
		"play":
			Smooth.polygon(ci, PackedVector2Array([p.call(0.3, 0.16), p.call(0.86, 0.5), p.call(0.3, 0.84)]), c)
		"gear":
			# A ring with eight teeth: a real hole in the middle, whatever is behind it.
			Smooth.ring(ci, p.call(0.5, 0.5), s * 0.25, s * 0.17, c)
			for i in 8:
				ci.draw_set_transform(p.call(0.5, 0.5), TAU * i / 8.0, Vector2.ONE)
				Smooth.rounded_rect(ci, Rect2(Vector2(-0.08, -0.47) * s, Vector2(0.16, 0.16) * s), s * 0.04, c)
			ci.draw_set_transform(Vector2.ZERO)
		"person":
			Smooth.circle(ci, p.call(0.5, 0.32), s * 0.18, c)
			Smooth.ellipse(ci, p.call(0.5, 0.86), Vector2(0.34, 0.3) * s, c)
		"people":
			Smooth.circle(ci, p.call(0.33, 0.34), s * 0.14, c.darkened(0.15))
			Smooth.ellipse(ci, p.call(0.33, 0.8), Vector2(0.24, 0.24) * s, c.darkened(0.15))
			Smooth.circle(ci, p.call(0.64, 0.38), s * 0.16, c)
			Smooth.ellipse(ci, p.call(0.64, 0.88), Vector2(0.28, 0.27) * s, c)
		"robot":
			Smooth.line(ci, PackedVector2Array([p.call(0.5, 0.2), p.call(0.5, 0.08)]), c, s * 0.05)
			Smooth.circle(ci, p.call(0.5, 0.07), s * 0.06, Palette.GOLD)
			Smooth.rounded_rect(ci, Rect2(p.call(0.16, 0.2), Vector2(0.68, 0.56) * s), s * 0.16, c)
			Smooth.circle(ci, p.call(0.36, 0.46), s * 0.08, hole)
			Smooth.circle(ci, p.call(0.64, 0.46), s * 0.08, hole)
			Smooth.rounded_rect(ci, Rect2(p.call(0.34, 0.62), Vector2(0.32, 0.06) * s), s * 0.03, hole)
			Smooth.rounded_rect(ci, Rect2(p.call(0.28, 0.8), Vector2(0.44, 0.14) * s), s * 0.06, c.darkened(0.2))
		"gift":
			Smooth.rounded_rect(ci, Rect2(p.call(0.12, 0.42), Vector2(0.76, 0.5) * s), s * 0.08, c)
			Smooth.rounded_rect(ci, Rect2(p.call(0.06, 0.3), Vector2(0.88, 0.18) * s), s * 0.06, c.lightened(0.15))
			Smooth.rounded_rect(ci, Rect2(p.call(0.43, 0.3), Vector2(0.14, 0.62) * s), s * 0.03, Palette.GOLD)
			Smooth.ellipse(ci, p.call(0.36, 0.22), Vector2(0.13, 0.08) * s, Palette.GOLD)
			Smooth.ellipse(ci, p.call(0.64, 0.22), Vector2(0.13, 0.08) * s, Palette.GOLD)
		"dice":
			Smooth.rounded_rect(ci, Rect2(p.call(0.1, 0.1), Vector2(0.8, 0.8) * s), s * 0.2, c)
			for spot in [Vector2(0.3, 0.3), Vector2(0.7, 0.3), Vector2(0.5, 0.5), Vector2(0.3, 0.7), Vector2(0.7, 0.7)]:
				Smooth.circle(ci, p.call(spot.x, spot.y), s * 0.075, hole)
		"palette":
			Smooth.circle(ci, p.call(0.5, 0.5), s * 0.42, c)
			var dots := [Color("#ef4444"), Color("#10b981"), Color("#f5b014"), Color("#3b82f6")]
			for i in 4:
				var angle := -PI * 0.85 + i * PI * 0.42
				Smooth.circle(ci, p.call(0.5, 0.5) + Vector2(cos(angle), sin(angle)) * s * 0.24, s * 0.085, hole if mono else dots[i])
			Smooth.circle(ci, p.call(0.62, 0.68), s * 0.09, hole)
		"sound":
			Smooth.polygon(ci, PackedVector2Array([p.call(0.1, 0.38), p.call(0.3, 0.38), p.call(0.52, 0.18), p.call(0.52, 0.82), p.call(0.3, 0.62), p.call(0.1, 0.62)]), c)
			ci.draw_arc(p.call(0.52, 0.5), s * 0.2, -0.9, 0.9, 16, c, s * 0.07, true)
			ci.draw_arc(p.call(0.52, 0.5), s * 0.36, -0.9, 0.9, 20, c, s * 0.07, true)
		"music":
			# Two quavers joined by a beam.
			Smooth.circle(ci, p.call(0.3, 0.74), s * 0.13, c)
			Smooth.circle(ci, p.call(0.74, 0.64), s * 0.13, c)
			Smooth.line(ci, PackedVector2Array([p.call(0.41, 0.74), p.call(0.41, 0.2)]), c, s * 0.07)
			Smooth.line(ci, PackedVector2Array([p.call(0.85, 0.64), p.call(0.85, 0.1)]), c, s * 0.07)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.38, 0.16), p.call(0.88, 0.06), p.call(0.88, 0.22), p.call(0.38, 0.32)]), c)
		"vibrate":
			Smooth.rounded_rect(ci, Rect2(p.call(0.32, 0.12), Vector2(0.36, 0.76) * s), s * 0.08, c)
			Smooth.rounded_rect(ci, Rect2(p.call(0.37, 0.2), Vector2(0.26, 0.54) * s), s * 0.04, hole)
			for side in [-1.0, 1.0]:
				var x: float = 0.5 + side * 0.32
				Smooth.line(ci, PackedVector2Array([p.call(x, 0.3), p.call(x + side * 0.06, 0.4), p.call(x, 0.5), p.call(x + side * 0.06, 0.6), p.call(x, 0.7)]), c, s * 0.05)
		"shake":
			ci.draw_set_transform(p.call(0.5, 0.5), -0.35, Vector2.ONE)
			Smooth.rounded_rect(ci, Rect2(Vector2(-0.17, -0.36) * s, Vector2(0.34, 0.72) * s), s * 0.08, c)
			Smooth.rounded_rect(ci, Rect2(Vector2(-0.12, -0.28) * s, Vector2(0.24, 0.5) * s), s * 0.04, hole)
			ci.draw_set_transform(Vector2.ZERO)
			ci.draw_arc(p.call(0.5, 0.5), s * 0.46, -2.6, -1.9, 10, c, s * 0.06, true)
			ci.draw_arc(p.call(0.5, 0.5), s * 0.46, 0.5, 1.2, 10, c, s * 0.06, true)
		"bolt":
			Smooth.polygon(ci, PackedVector2Array([p.call(0.58, 0.06), p.call(0.18, 0.56), p.call(0.46, 0.56), p.call(0.4, 0.94), p.call(0.82, 0.42), p.call(0.54, 0.42)]), c)
		"bell":
			Smooth.circle(ci, p.call(0.5, 0.12), s * 0.07, c)
			Smooth.circle(ci, p.call(0.5, 0.42), s * 0.27, c)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.23, 0.42), p.call(0.77, 0.42), p.call(0.88, 0.74), p.call(0.12, 0.74)]), c)
			Smooth.rounded_rect(ci, Rect2(p.call(0.06, 0.68), Vector2(0.88, 0.12) * s), s * 0.06, c)
			Smooth.circle(ci, p.call(0.5, 0.87), s * 0.09, c)
		"plus":
			Smooth.line(ci, PackedVector2Array([p.call(0.5, 0.2), p.call(0.5, 0.8)]), c, s * 0.16)
			Smooth.line(ci, PackedVector2Array([p.call(0.2, 0.5), p.call(0.8, 0.5)]), c, s * 0.16)
		"flag":
			Smooth.line(ci, PackedVector2Array([p.call(0.24, 0.1), p.call(0.24, 0.9)]), c, s * 0.08)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.28, 0.12), p.call(0.84, 0.28), p.call(0.28, 0.5)]), c)
		"bag":
			Smooth.rounded_rect(ci, Rect2(p.call(0.14, 0.32), Vector2(0.72, 0.6) * s), s * 0.12, c)
			ci.draw_arc(p.call(0.5, 0.34), s * 0.18, PI, TAU, 20, c, s * 0.08, true)
			Smooth.circle(ci, p.call(0.36, 0.48), s * 0.05, hole)
			Smooth.circle(ci, p.call(0.64, 0.48), s * 0.05, hole)
		"home":
			Smooth.polygon(ci, PackedVector2Array([p.call(0.5, 0.1), p.call(0.92, 0.46), p.call(0.08, 0.46)]), c)
			Smooth.rounded_rect(ci, Rect2(p.call(0.18, 0.4), Vector2(0.64, 0.5) * s), s * 0.08, c)
			Smooth.rounded_rect(ci, Rect2(p.call(0.41, 0.6), Vector2(0.18, 0.3) * s), s * 0.05, hole)
		"search":
			Smooth.ring(ci, p.call(0.44, 0.44), s * 0.26, s * 0.09, c)
			Smooth.line(ci, PackedVector2Array([p.call(0.63, 0.63), p.call(0.86, 0.86)]), c, s * 0.11)
		"more":
			Smooth.circle(ci, p.call(0.34, 0.5), s * 0.08, c)
			Smooth.circle(ci, p.call(0.66, 0.5), s * 0.08, c)
		"arrow":
			Smooth.line(ci, PackedVector2Array([p.call(0.16, 0.5), p.call(0.8, 0.5)]), c, s * 0.08)
			Smooth.line(ci, PackedVector2Array([p.call(0.58, 0.28), p.call(0.82, 0.5), p.call(0.58, 0.72)]), c, s * 0.08)
		"online":
			Smooth.line(ci, PackedVector2Array([p.call(0.24, 0.76), p.call(0.74, 0.26)]), c, s * 0.11)
			Smooth.line(ci, PackedVector2Array([p.call(0.38, 0.24), p.call(0.76, 0.24), p.call(0.76, 0.62)]), c, s * 0.11)
		"info":
			Smooth.ring(ci, p.call(0.5, 0.5), s * 0.4, s * 0.08, c)
			Smooth.circle(ci, p.call(0.5, 0.32), s * 0.06, c)
			Smooth.line(ci, PackedVector2Array([p.call(0.5, 0.46), p.call(0.5, 0.72)]), c, s * 0.1)
		"share":
			Smooth.line(ci, PackedVector2Array([p.call(0.3, 0.7), p.call(0.72, 0.28)]), c, s * 0.09)
			Smooth.line(ci, PackedVector2Array([p.call(0.42, 0.26), p.call(0.74, 0.26), p.call(0.74, 0.58)]), c, s * 0.09)
		"chat":
			Smooth.rounded_rect(ci, Rect2(p.call(0.12, 0.16), Vector2(0.76, 0.54) * s), s * 0.16, c)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.3, 0.66), p.call(0.5, 0.66), p.call(0.28, 0.86)]), c)
		"chart":
			for i in 3:
				var h: float = [0.36, 0.6, 0.48][i]
				Smooth.rounded_rect(ci, Rect2(p.call(0.16 + i * 0.26, 0.86 - h), Vector2(0.18, h) * s), s * 0.05, c)
		"globe":
			Smooth.ring(ci, p.call(0.5, 0.5), s * 0.4, s * 0.07, c)
			ci.draw_arc(p.call(0.5, 0.5), s * 0.4, 0, TAU, 32, c, s * 0.06, true)
			Smooth.line(ci, PackedVector2Array([p.call(0.12, 0.5), p.call(0.88, 0.5)]), c, s * 0.06)
			ci.draw_set_transform(p.call(0.5, 0.5), 0.0, Vector2(0.45, 1.0))
			Smooth.ring(ci, Vector2.ZERO, s * 0.4, s * 0.12, c)
			ci.draw_set_transform(Vector2.ZERO)
		"medal":
			Smooth.polygon(ci, PackedVector2Array([p.call(0.3, 0.06), p.call(0.46, 0.06), p.call(0.56, 0.4), p.call(0.4, 0.4)]), c.darkened(0.2))
			Smooth.polygon(ci, PackedVector2Array([p.call(0.54, 0.06), p.call(0.7, 0.06), p.call(0.6, 0.4), p.call(0.44, 0.4)]), c.darkened(0.1))
			Smooth.circle(ci, p.call(0.5, 0.64), s * 0.28, c)
			Smooth.polygon(ci, Smooth.star(p.call(0.5, 0.64), s * 0.15), hole)
		"pawn":
			Smooth.circle(ci, p.call(0.5, 0.24), s * 0.16, c)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.38, 0.38), p.call(0.62, 0.38), p.call(0.7, 0.78), p.call(0.3, 0.78)]), c)
			Smooth.rounded_rect(ci, Rect2(p.call(0.18, 0.76), Vector2(0.64, 0.14) * s), s * 0.05, c)
		"throne":
			Smooth.rounded_rect(ci, Rect2(p.call(0.26, 0.08), Vector2(0.48, 0.56) * s), s * 0.22, c)
			Smooth.rounded_rect(ci, Rect2(p.call(0.18, 0.56), Vector2(0.64, 0.16) * s), s * 0.06, c)
			Smooth.rounded_rect(ci, Rect2(p.call(0.24, 0.72), Vector2(0.1, 0.2) * s), s * 0.03, c)
			Smooth.rounded_rect(ci, Rect2(p.call(0.66, 0.72), Vector2(0.1, 0.2) * s), s * 0.03, c)
		_:
			Smooth.circle(ci, p.call(0.5, 0.5), s * 0.4, c)
