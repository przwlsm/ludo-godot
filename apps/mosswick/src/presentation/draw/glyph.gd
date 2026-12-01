class_name Glyph
## Chunky, rounded icons drawn in code, so they stay sharp at any size and take
## any colour. Each icon fits a square `rect`.

const NAMES := [
	"back", "close", "undo", "restart", "lamp", "leaf", "plus", "gear", "play", "star", "check", "home", "acorn", "lock",
	"calendar", "shop", "book", "music", "user", "arrow", "sprout", "map", "flame", "snow", "chest", "eye", "help",
	"share", "friends", "fish", "tower", "grid", "timer",
	"moon", "pebble", "compass", "keys", "shield", "owl", "bolt", "prism", "crown", "boot", "trophy", "comet", "wind",
	"maple", "onsen", "bell", "cup", "hat", "sun",
]


static func draw(ci: CanvasItem, icon: String, rect: Rect2, color: Color) -> void:
	var s := minf(rect.size.x, rect.size.y)
	var o := rect.get_center() - Vector2(s, s) / 2.0
	var w := maxf(2.0, s * 0.12)
	var p := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	match icon:
		"back":
			Smooth.line(ci, PackedVector2Array([p.call(0.8, 0.5), p.call(0.22, 0.5)]), color, w)
			Smooth.line(ci, PackedVector2Array([p.call(0.47, 0.22), p.call(0.2, 0.5), p.call(0.47, 0.78)]), color, w)
		"close":
			Smooth.line(ci, PackedVector2Array([p.call(0.25, 0.25), p.call(0.75, 0.75)]), color, w * 1.1)
			Smooth.line(ci, PackedVector2Array([p.call(0.75, 0.25), p.call(0.25, 0.75)]), color, w * 1.1)
		"plus":
			Smooth.line(ci, PackedVector2Array([p.call(0.5, 0.2), p.call(0.5, 0.8)]), color, w * 1.1)
			Smooth.line(ci, PackedVector2Array([p.call(0.2, 0.5), p.call(0.8, 0.5)]), color, w * 1.1)
		"undo":
			Smooth.line(ci, _arc(p.call(0.52, 0.56), s * 0.27, -PI * 0.95, PI * 0.55), color, w)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.1, 0.5), p.call(0.4, 0.5), p.call(0.25, 0.28)]), color)
		"restart":
			Smooth.line(ci, _arc(p.call(0.5, 0.52), s * 0.29, -PI * 0.35, PI * 1.35), color, w)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.62, 0.12), p.call(0.86, 0.32), p.call(0.58, 0.4)]), color)
		"lamp":
			Smooth.circle(ci, p.call(0.5, 0.42), s * 0.27, color)
			Smooth.rounded_rect(ci, Rect2(p.call(0.37, 0.62), Vector2(0.26, 0.2) * s), s * 0.05, color)
			Smooth.circle(ci, p.call(0.42, 0.36), s * 0.07, Color(1, 1, 1, 0.65))
		"leaf":
			Smooth.polygon(ci, leaf_points(p.call(0.5, 0.5), s * 0.42, -0.6), color)
		"gear":
			for i in 8:
				var a := TAU * i / 8.0
				Smooth.circle(ci, p.call(0.5, 0.5) + Vector2.from_angle(a) * s * 0.3, s * 0.1, color)
			Smooth.circle(ci, p.call(0.5, 0.5), s * 0.3, color)
			Smooth.circle(ci, p.call(0.5, 0.5), s * 0.12, Color(1, 1, 1, 0.9))
		"play":
			Smooth.polygon(ci, PackedVector2Array([p.call(0.3, 0.2), p.call(0.82, 0.5), p.call(0.3, 0.8)]), color)
		"star":
			Smooth.polygon(ci, Smooth.star(p.call(0.5, 0.53), s * 0.44), color)
		"check":
			Smooth.line(ci, PackedVector2Array([p.call(0.2, 0.52), p.call(0.42, 0.74), p.call(0.82, 0.28)]), color, w * 1.1)
		"home":
			Smooth.polygon(ci, PackedVector2Array([p.call(0.5, 0.14), p.call(0.88, 0.48), p.call(0.12, 0.48)]), color)
			Smooth.rounded_rect(ci, Rect2(p.call(0.22, 0.44), Vector2(0.56, 0.42) * s), s * 0.06, color)
		"acorn":
			Smooth.ellipse(ci, p.call(0.5, 0.6), Vector2(0.27, 0.3) * s, color)
			Smooth.ellipse(ci, p.call(0.5, 0.36), Vector2(0.33, 0.15) * s, color.darkened(0.35))
			Smooth.line(ci, PackedVector2Array([p.call(0.5, 0.22), p.call(0.56, 0.1)]), color.darkened(0.35), w * 0.7)
		"lock":
			Smooth.line(ci, _arc(p.call(0.5, 0.42), s * 0.18, PI, TAU), color, w)
			Smooth.rounded_rect(ci, Rect2(p.call(0.24, 0.42), Vector2(0.52, 0.42) * s), s * 0.08, color)
		"calendar":
			Smooth.rounded_rect(ci, Rect2(p.call(0.16, 0.22), Vector2(0.68, 0.62) * s), s * 0.1, color)
			Smooth.rounded_rect(ci, Rect2(p.call(0.24, 0.42), Vector2(0.52, 0.34) * s), s * 0.04, Color(1, 1, 1, 0.85))
			for x: float in [0.33, 0.67]:
				Smooth.line(ci, PackedVector2Array([p.call(x, 0.12), p.call(x, 0.3)]), color, w)
			for cell in 6:
				Smooth.circle(ci, p.call(0.34 + (cell % 3) * 0.16, 0.51 + floorf(cell / 3.0) * 0.16), s * 0.035, color)
		"shop":
			Smooth.rounded_rect(ci, Rect2(p.call(0.2, 0.46), Vector2(0.6, 0.38) * s), s * 0.06, color)
			Smooth.rounded_rect(ci, Rect2(p.call(0.42, 0.6), Vector2(0.16, 0.24) * s), s * 0.03, Color(1, 1, 1, 0.85))
			for i in 4:
				Smooth.circle(ci, p.call(0.23 + i * 0.18, 0.4), s * 0.1, color)
			Smooth.rounded_rect(ci, Rect2(p.call(0.14, 0.16), Vector2(0.72, 0.2) * s), s * 0.05, color)
		"book":
			for side: float in [-1.0, 1.0]:
				var page := PackedVector2Array([p.call(0.5, 0.3), p.call(0.5 + side * 0.36, 0.22), p.call(0.5 + side * 0.36, 0.74), p.call(0.5, 0.82)])
				Smooth.polygon(ci, page, color)
			Smooth.line(ci, PackedVector2Array([p.call(0.5, 0.32), p.call(0.5, 0.8)]), Color(1, 1, 1, 0.85), w * 0.5)
		"music":
			Smooth.circle(ci, p.call(0.36, 0.72), s * 0.13, color)
			Smooth.line(ci, PackedVector2Array([p.call(0.47, 0.72), p.call(0.47, 0.18), p.call(0.72, 0.28)]), color, w)
		"user":
			Smooth.circle(ci, p.call(0.5, 0.34), s * 0.16, color)
			Smooth.ellipse(ci, p.call(0.5, 0.78), Vector2(0.3, 0.18) * s, color)
		"arrow":
			Smooth.line(ci, PackedVector2Array([p.call(0.2, 0.5), p.call(0.78, 0.5)]), color, w)
			Smooth.line(ci, PackedVector2Array([p.call(0.53, 0.25), p.call(0.8, 0.5), p.call(0.53, 0.75)]), color, w)
		"sprout":
			Smooth.line(ci, PackedVector2Array([p.call(0.5, 0.88), p.call(0.5, 0.5)]), color, w)
			Smooth.polygon(ci, leaf_points(p.call(0.32, 0.4), s * 0.44, 0.62), color)
			Smooth.polygon(ci, leaf_points(p.call(0.67, 0.31), s * 0.48, -0.71), color)
		"map":
			var fold := PackedVector2Array([p.call(0.14, 0.24), p.call(0.38, 0.16), p.call(0.62, 0.24), p.call(0.86, 0.16), p.call(0.86, 0.76), p.call(0.62, 0.84), p.call(0.38, 0.76), p.call(0.14, 0.84)])
			Smooth.polygon(ci, fold, color)
			for x: float in [0.38, 0.62]:
				Smooth.line(ci, PackedVector2Array([p.call(x, 0.2 if x < 0.5 else 0.28), p.call(x, 0.72 if x < 0.5 else 0.8)]), Color(1, 1, 1, 0.8), w * 0.45)
		"flame":
			var outer := PackedVector2Array()
			for i in 25:
				var t := TAU * i / 24.0
				var r := 0.3 * (1.0 + 0.55 * maxf(0.0, -sin(t)) ** 3)
				outer.append(p.call(0.5 + cos(t) * 0.3, 0.6 + sin(t) * r))
			Smooth.polygon(ci, outer, color)
			Smooth.circle(ci, p.call(0.5, 0.68), s * 0.12, Color(1, 1, 1, 0.55))
		"snow":
			for i in 3:
				var a := PI * i / 3.0
				var d := Vector2.from_angle(a) * s * 0.36
				Smooth.line(ci, PackedVector2Array([p.call(0.5, 0.5) - d, p.call(0.5, 0.5) + d]), color, w)
			Smooth.circle(ci, p.call(0.5, 0.5), s * 0.09, color)
		"tower":
			Smooth.circle(ci, p.call(0.5, 0.3), s * 0.2, color.darkened(0.15))
			Smooth.rounded_rect(ci, Rect2(p.call(0.27, 0.28), Vector2(0.46, 0.06) * s), s * 0.02, color.darkened(0.15))
			Smooth.rounded_rect(ci, Rect2(p.call(0.3, 0.34), Vector2(0.4, 0.54) * s), s * 0.04, color)
			Smooth.rounded_rect(ci, Rect2(p.call(0.44, 0.48), Vector2(0.12, 0.16) * s), s * 0.06, Color(1, 0.85, 0.5, 0.95))
			Smooth.rounded_rect(ci, Rect2(p.call(0.43, 0.72), Vector2(0.14, 0.16) * s), s * 0.03, Color(1, 1, 1, 0.75))
		"grid":
			for cell in 4:
				Smooth.rounded_rect(ci, Rect2(p.call(0.16 + (cell % 2) * 0.36, 0.16 + floorf(cell / 2.0) * 0.36), Vector2(0.3, 0.3) * s), s * 0.07, color)
		"timer":
			Smooth.line(ci, _arc(p.call(0.5, 0.56), s * 0.3, 0.0, TAU), color, w * 0.8)
			Smooth.line(ci, PackedVector2Array([p.call(0.5, 0.56), p.call(0.5, 0.38)]), color, w * 0.8)
			Smooth.line(ci, PackedVector2Array([p.call(0.5, 0.56), p.call(0.63, 0.63)]), color, w * 0.8)
			Smooth.rounded_rect(ci, Rect2(p.call(0.4, 0.1), Vector2(0.2, 0.08) * s), s * 0.03, color)
		"moon":
			Smooth.polygon(ci, _crescent(p.call(0.5, 0.5), s * 0.38), color)
		"pebble":
			Smooth.ellipse(ci, p.call(0.5, 0.58), Vector2(0.38, 0.27) * s, color)
			Smooth.ellipse(ci, p.call(0.4, 0.5), Vector2(0.12, 0.06) * s, Color(1, 1, 1, 0.45))
		"compass":
			Smooth.line(ci, _arc(p.call(0.5, 0.5), s * 0.36, 0.0, TAU), color, w * 0.8)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.5, 0.18), p.call(0.6, 0.5), p.call(0.5, 0.82), p.call(0.4, 0.5)]), color)
			Smooth.circle(ci, p.call(0.5, 0.5), s * 0.05, Color(1, 1, 1, 0.9))
		"keys":
			for k in 2:
				var x := 0.36 + k * 0.28
				Smooth.line(ci, _arc(p.call(x, 0.28), s * 0.11, 0.0, TAU), color, w * 0.7)
				Smooth.line(ci, PackedVector2Array([p.call(x, 0.39), p.call(x, 0.84)]), color, w * 0.8)
				Smooth.line(ci, PackedVector2Array([p.call(x, 0.66), p.call(x + 0.1, 0.66)]), color, w * 0.7)
				Smooth.line(ci, PackedVector2Array([p.call(x, 0.78), p.call(x + 0.08, 0.78)]), color, w * 0.7)
		"shield":
			Smooth.polygon(ci, PackedVector2Array([p.call(0.5, 0.12), p.call(0.82, 0.24), p.call(0.78, 0.56), p.call(0.5, 0.88), p.call(0.22, 0.56), p.call(0.18, 0.24)]), color)
			Smooth.line(ci, PackedVector2Array([p.call(0.36, 0.5), p.call(0.47, 0.61), p.call(0.66, 0.38)]), Color(1, 1, 1, 0.9), w * 0.8)
		"owl":
			Smooth.ellipse(ci, p.call(0.5, 0.58), Vector2(0.3, 0.32) * s, color)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.22, 0.34), p.call(0.28, 0.14), p.call(0.4, 0.3)]), color)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.78, 0.34), p.call(0.72, 0.14), p.call(0.6, 0.3)]), color)
			for x: float in [0.38, 0.62]:
				Smooth.circle(ci, p.call(x, 0.46), s * 0.1, Color(1, 1, 1, 0.92))
				Smooth.circle(ci, p.call(x, 0.47), s * 0.045, color)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.45, 0.56), p.call(0.55, 0.56), p.call(0.5, 0.65)]), Color(1, 0.85, 0.4, 0.95))
		"bolt":
			Smooth.polygon(ci, PackedVector2Array([p.call(0.58, 0.08), p.call(0.24, 0.56), p.call(0.48, 0.56), p.call(0.4, 0.92), p.call(0.78, 0.42), p.call(0.54, 0.42)]), color)
		"prism":
			Smooth.polygon(ci, PackedVector2Array([p.call(0.5, 0.14), p.call(0.84, 0.8), p.call(0.16, 0.8)]), color)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.5, 0.14), p.call(0.58, 0.8), p.call(0.16, 0.8)]), Color(1, 1, 1, 0.3))
		"crown":
			Smooth.polygon(ci, PackedVector2Array([p.call(0.14, 0.32), p.call(0.32, 0.52), p.call(0.5, 0.22), p.call(0.68, 0.52), p.call(0.86, 0.32), p.call(0.8, 0.76), p.call(0.2, 0.76)]), color)
			for x: float in [0.14, 0.5, 0.86]:
				Smooth.circle(ci, p.call(x, 0.27 if x != 0.5 else 0.18), s * 0.06, color)
			Smooth.rounded_rect(ci, Rect2(p.call(0.2, 0.68), Vector2(0.6, 0.08) * s), s * 0.02, Color(1, 1, 1, 0.4))
		"boot":
			Smooth.rounded_rect(ci, Rect2(p.call(0.3, 0.14), Vector2(0.3, 0.5) * s), s * 0.06, color)
			Smooth.rounded_rect(ci, Rect2(p.call(0.3, 0.56), Vector2(0.52, 0.26) * s), s * 0.12, color)
			Smooth.rounded_rect(ci, Rect2(p.call(0.28, 0.8), Vector2(0.56, 0.06) * s), s * 0.03, color.darkened(0.3))
		"trophy":
			Smooth.polygon(ci, PackedVector2Array([p.call(0.26, 0.16), p.call(0.74, 0.16), p.call(0.68, 0.48), p.call(0.5, 0.58), p.call(0.32, 0.48)]), color)
			Smooth.line(ci, _arc(p.call(0.26, 0.3), s * 0.1, PI * 0.5, PI * 1.5), color, w * 0.7)
			Smooth.line(ci, _arc(p.call(0.74, 0.3), s * 0.1, -PI * 0.5, PI * 0.5), color, w * 0.7)
			Smooth.rounded_rect(ci, Rect2(p.call(0.45, 0.56), Vector2(0.1, 0.16) * s), 0.0, color)
			Smooth.rounded_rect(ci, Rect2(p.call(0.3, 0.72), Vector2(0.4, 0.12) * s), s * 0.03, color)
		"comet":
			Smooth.polygon(ci, PackedVector2Array([p.call(0.12, 0.2), p.call(0.66, 0.5), p.call(0.5, 0.66)]), Color(color, 0.55))
			Smooth.polygon(ci, Smooth.star(p.call(0.64, 0.62), s * 0.24), color)
		"wind":
			for k in 3:
				var y := 0.3 + k * 0.2
				var reach := 0.7 - absf(k - 1) * 0.12
				Smooth.line(ci, PackedVector2Array([p.call(0.14, y), p.call(reach, y)]), color, w * 0.8)
				Smooth.line(ci, _arc(p.call(reach, y - 0.07), s * 0.07, PI * 0.5, PI * 2.2), color, w * 0.7)
		"maple":
			var pts := PackedVector2Array()
			for k in 10:
				var a := -PI / 2.0 + TAU * k / 10.0
				var rr := 0.4 if k % 2 == 0 else 0.18
				pts.append(p.call(0.5 + cos(a) * rr, 0.48 + sin(a) * rr))
			Smooth.polygon(ci, pts, color)
			Smooth.line(ci, PackedVector2Array([p.call(0.5, 0.55), p.call(0.5, 0.9)]), color, w * 0.6)
		"onsen":
			Smooth.ellipse(ci, p.call(0.5, 0.74), Vector2(0.38, 0.13) * s, color)
			for x: float in [0.34, 0.5, 0.66]:
				var steam := PackedVector2Array()
				for k in 7:
					var t := k / 6.0
					steam.append(p.call(x + sin(t * TAU) * 0.04, 0.58 - t * 0.42))
				Smooth.line(ci, steam, color, w * 0.6)
		"bell":
			Smooth.polygon(ci, PackedVector2Array([p.call(0.5, 0.14), p.call(0.68, 0.26), p.call(0.72, 0.6), p.call(0.84, 0.72), p.call(0.16, 0.72), p.call(0.28, 0.6), p.call(0.32, 0.26)]), color)
			Smooth.circle(ci, p.call(0.5, 0.8), s * 0.08, color)
		"cup":
			Smooth.rounded_rect(ci, Rect2(p.call(0.18, 0.38), Vector2(0.5, 0.38) * s), s * 0.12, color)
			Smooth.line(ci, _arc(p.call(0.7, 0.54), s * 0.1, -PI * 0.5, PI * 0.5), color, w * 0.7)
			Smooth.line(ci, PackedVector2Array([p.call(0.36, 0.3), p.call(0.4, 0.16)]), color, w * 0.5)
			Smooth.line(ci, PackedVector2Array([p.call(0.5, 0.3), p.call(0.54, 0.16)]), color, w * 0.5)
		"hat":
			Smooth.ellipse(ci, p.call(0.5, 0.72), Vector2(0.4, 0.1) * s, color)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.3, 0.72), p.call(0.5, 0.14), p.call(0.7, 0.72)]), color)
			Smooth.rounded_rect(ci, Rect2(p.call(0.33, 0.56), Vector2(0.34, 0.08) * s), s * 0.02, Color(1, 1, 1, 0.45))
		"sun":
			for k in 8:
				var a := TAU * k / 8.0
				Smooth.line(ci, PackedVector2Array([p.call(0.5, 0.5) + Vector2.from_angle(a) * s * 0.3, p.call(0.5, 0.5) + Vector2.from_angle(a) * s * 0.44]), color, w * 0.7)
			Smooth.circle(ci, p.call(0.5, 0.5), s * 0.22, color)
		"fish":
			Smooth.ellipse(ci, p.call(0.44, 0.5), Vector2(0.32, 0.2) * s, color)
			Smooth.polygon(ci, PackedVector2Array([p.call(0.7, 0.5), p.call(0.92, 0.3), p.call(0.92, 0.7)]), color)
			Smooth.circle(ci, p.call(0.3, 0.46), s * 0.045, Color(1, 1, 1, 0.9))
		"chest":
			Smooth.rounded_rect(ci, Rect2(p.call(0.14, 0.42), Vector2(0.72, 0.42) * s), s * 0.06, color)
			Smooth.rounded_rect(ci, Rect2(p.call(0.14, 0.2), Vector2(0.72, 0.26) * s), s * 0.12, color.darkened(0.2))
			Smooth.rounded_rect(ci, Rect2(p.call(0.43, 0.38), Vector2(0.14, 0.16) * s), s * 0.03, Color(1, 1, 1, 0.85))
		"eye":
			# An outlined almond and a solid pupil: reads in any one colour.
			var upper := PackedVector2Array()
			var lower := PackedVector2Array()
			for i in 17:
				var t := i / 16.0
				var lift := sin(t * PI) * 0.27
				upper.append(p.call(0.08 + 0.84 * t, 0.5 - lift))
				lower.append(p.call(0.08 + 0.84 * t, 0.5 + lift))
			Smooth.line(ci, upper, color, w * 0.8)
			Smooth.line(ci, lower, color, w * 0.8)
			Smooth.circle(ci, p.call(0.5, 0.5), s * 0.16, color)
		"help":
			Smooth.line(ci, _arc(p.call(0.5, 0.36), s * 0.19, PI * 1.05, PI * 2.45), color, w)
			Smooth.line(ci, PackedVector2Array([p.call(0.5, 0.55), p.call(0.5, 0.64)]), color, w)
			Smooth.circle(ci, p.call(0.5, 0.82), w * 0.62, color)
		"share":
			Smooth.line(ci, PackedVector2Array([p.call(0.7, 0.24), p.call(0.3, 0.5), p.call(0.7, 0.76)]), color, w * 0.8)
			for dot: Vector2 in [Vector2(0.7, 0.24), Vector2(0.3, 0.5), Vector2(0.7, 0.76)]:
				Smooth.circle(ci, p.call(dot.x, dot.y), s * 0.14, color)
		"friends":
			Smooth.circle(ci, p.call(0.66, 0.34), s * 0.13, color.darkened(0.2))
			Smooth.ellipse(ci, p.call(0.68, 0.72), Vector2(0.22, 0.15) * s, color.darkened(0.2))
			Smooth.circle(ci, p.call(0.38, 0.38), s * 0.15, color)
			Smooth.ellipse(ci, p.call(0.38, 0.78), Vector2(0.27, 0.17) * s, color)
		_:
			Smooth.circle(ci, p.call(0.5, 0.5), s * 0.2, color)


## A moss leaf: two curved sides meeting in points, tilted by `angle`.
static func leaf_points(center: Vector2, length: float, angle := 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := 14
	for side: float in [1.0, -1.0]:
		for i in steps + 1:
			var t := float(i) / steps
			if side < 0:
				t = 1.0 - t
			var along := (t - 0.5) * length
			var across := sin(t * PI) * length * 0.32 * side
			points.append(center + Vector2(along, across).rotated(angle))
	return points


## A crescent facing left: the outer arc of a disc, closed by a curve that
## bulges back toward its middle.
static func _crescent(c: Vector2, r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 25:
		var a := lerpf(PI / 3.0, PI * 5.0 / 3.0, k / 24.0)
		out.append(c + Vector2.from_angle(a) * r)
	var start := c + Vector2(0.5, -0.866) * r
	var end := c + Vector2(0.5, 0.866) * r
	var control := c + Vector2(-0.6 * r, 0)
	for k in range(1, 24):
		var t := k / 24.0
		out.append(start.lerp(control, t).lerp(control.lerp(end, t), t))
	return out


static func _arc(center: Vector2, radius: float, from: float, to: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := 18
	for i in steps + 1:
		points.append(center + Vector2.from_angle(lerpf(from, to, float(i) / steps)) * radius)
	return points
