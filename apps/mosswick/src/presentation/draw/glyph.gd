class_name Glyph
## Chunky, rounded icons drawn in code, so they stay sharp at any size and take
## any colour. Each icon fits a square `rect`.

const NAMES := [
	"back", "close", "undo", "restart", "lamp", "leaf", "plus", "gear", "play", "star", "check", "home", "acorn", "lock",
	"calendar", "shop", "book", "music", "user", "arrow", "sprout", "map", "flame", "snow", "chest", "eye", "help",
	"share", "friends",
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
		"chest":
			Smooth.rounded_rect(ci, Rect2(p.call(0.14, 0.42), Vector2(0.72, 0.42) * s), s * 0.06, color)
			Smooth.rounded_rect(ci, Rect2(p.call(0.14, 0.2), Vector2(0.72, 0.26) * s), s * 0.12, color.darkened(0.2))
			Smooth.rounded_rect(ci, Rect2(p.call(0.43, 0.38), Vector2(0.14, 0.16) * s), s * 0.03, Color(1, 1, 1, 0.85))
		"eye":
			Smooth.ellipse(ci, p.call(0.5, 0.5), Vector2(0.4, 0.24) * s, color)
			Smooth.circle(ci, p.call(0.5, 0.5), s * 0.14, Color(1, 1, 1, 0.9))
			Smooth.circle(ci, p.call(0.5, 0.5), s * 0.07, color)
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


static func _arc(center: Vector2, radius: float, from: float, to: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var steps := 18
	for i in steps + 1:
		points.append(center + Vector2.from_angle(lerpf(from, to, float(i) / steps)) * radius)
	return points
