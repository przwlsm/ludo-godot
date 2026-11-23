class_name RegionPatterns
## Ten faint patterns, one per region, so regions can be told apart without
## colour (spec §11, colour-blind setting). None looks like a leaf or a ×, so
## a pattern is never mistaken for a mark.

const COUNT := 10
const NAMES := ["dots", "stripes", "waves", "rings", "squares", "lines", "zigzag", "triangles", "diamonds", "bars"]


static func draw(ci: CanvasItem, kind: int, rect: Rect2, color: Color) -> void:
	var r := rect.grow(-rect.size.x * 0.2)
	var w := maxf(1.5, rect.size.x * 0.045)
	var p := func(x: float, y: float) -> Vector2: return r.position + Vector2(x, y) * r.size
	match posmod(kind, COUNT):
		0:  # dots
			for y in 3:
				for x in 3:
					Smooth.circle(ci, p.call(x / 2.0, y / 2.0), w * 0.9, color)
		1:  # diagonal stripes, clipped to the square by construction
			for c: float in [0.5, 1.0, 1.5]:
				var a: Vector2 = p.call(0.0, c) if c <= 1.0 else p.call(c - 1.0, 1.0)
				var b: Vector2 = p.call(c, 0.0) if c <= 1.0 else p.call(1.0, c - 1.0)
				Smooth.line(ci, PackedVector2Array([a, b]), color, w)
		2:  # waves
			for row: float in [0.3, 0.75]:
				var points := PackedVector2Array()
				for i in 13:
					var t := i / 12.0
					points.append(p.call(t, row + sin(t * TAU) * 0.12))
				Smooth.line(ci, points, color, w)
		3:  # ring with a dot
			Smooth.ring(ci, r.get_center(), r.size.x * 0.4, w, color)
			Smooth.circle(ci, r.get_center(), w, color)
		4:  # small squares
			for y in 2:
				for x in 2:
					Smooth.rounded_rect(ci, Rect2(p.call(0.12 + x * 0.52, 0.12 + y * 0.52), r.size * 0.24), w * 0.6, color)
		5:  # horizontal lines
			for y: float in [0.15, 0.5, 0.85]:
				Smooth.line(ci, PackedVector2Array([p.call(0.0, y), p.call(1.0, y)]), color, w)
		6:  # zigzag
			var zig := PackedVector2Array()
			for i in 7:
				zig.append(p.call(i / 6.0, 0.35 if i % 2 == 0 else 0.65))
			Smooth.line(ci, zig, color, w)
		7:  # triangles
			for x: float in [0.0, 0.55]:
				Smooth.polygon(ci, PackedVector2Array([p.call(x + 0.22, 0.25), p.call(x + 0.45, 0.7), p.call(x, 0.7)]), color)
		8:  # diamond outline
			var d := PackedVector2Array([p.call(0.5, 0.0), p.call(1.0, 0.5), p.call(0.5, 1.0), p.call(0.0, 0.5), p.call(0.5, 0.0)])
			Smooth.line(ci, d, color, w)
		9:  # vertical bars
			for x: float in [0.15, 0.5, 0.85]:
				Smooth.line(ci, PackedVector2Array([p.call(x, 0.0), p.call(x, 1.0)]), color, w)
