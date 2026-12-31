class_name TileMarks
## What lies on a tile, drawn by BoardView: a moss leaf or a stepping stone.

## A leaf mark's length, as a share of a tile (small and neat).
const LEAF_LENGTH := 0.32


## A moss leaf: a short stem, the leaf, then a soft midrib that stops short of
## the tip. `size_scale` scales it; `growth` (0..1) also turns it as it grows in.
static func leaf(ci: CanvasItem, center: Vector2, cell_size: float, size_scale: float, colour: Color, growth: float) -> void:
	var angle := -0.65 + (1.0 - growth) * 1.2
	var length := cell_size * LEAF_LENGTH * size_scale
	var along := Vector2.RIGHT.rotated(angle)
	Smooth.line(ci, PackedVector2Array([center - along * length * 0.5, center - along * length * 0.64]), colour, maxf(2.0, cell_size * 0.035))
	Smooth.polygon(ci, Glyph.leaf_points(center, length, angle), colour)
	Smooth.line(ci, PackedVector2Array([center - along * length * 0.34, center + along * length * 0.22]), Color(colour.darkened(0.3), colour.a * 0.7 * growth), maxf(1.2, cell_size * 0.016))


## A stepping stone: a rounded grey pebble with a soft shadow and a shine.
static func stone(ci: CanvasItem, face: Rect2, dimmed: bool) -> void:
	var c := face.get_center()
	var r := face.size.x * 0.32
	var alpha := 0.6 if dimmed else 1.0
	Smooth.ellipse(ci, c + Vector2(0, r * 0.22), Vector2(r * 1.08, r * 0.8), Color(0.2, 0.15, 0.1, 0.22 * alpha))
	Smooth.ellipse(ci, c, Vector2(r * 1.05, r * 0.82), Color(0.56, 0.55, 0.52, alpha))
	Smooth.ellipse(ci, c - Vector2(0, r * 0.08), Vector2(r * 0.92, r * 0.66), Color(0.7, 0.69, 0.65, alpha))
	Smooth.ellipse(ci, c + Vector2(-r * 0.32, -r * 0.3), Vector2(r * 0.28, r * 0.14), Color(1, 1, 1, 0.45 * alpha))
	Smooth.circle(ci, c + Vector2(r * 0.4, r * 0.12), r * 0.09, Color(0.46, 0.45, 0.42, alpha))
