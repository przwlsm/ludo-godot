class_name Shapes
## Outlines for clipping effects to rounded shapes (a shine that sweeps across
## a button must stay inside it).


## A rounded rectangle as a polygon.
static func rounded_rect(rect: Rect2, radius: float, steps := 6) -> PackedVector2Array:
	var r := minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
	var points := PackedVector2Array()
	var corners := [
		[rect.position + Vector2(rect.size.x - r, r), -PI / 2],
		[rect.position + Vector2(rect.size.x - r, rect.size.y - r), 0.0],
		[rect.position + Vector2(r, rect.size.y - r), PI / 2],
		[rect.position + Vector2(r, r), PI],
	]
	for corner: Array in corners:
		for i in steps + 1:
			points.append(corner[0] + Vector2.from_angle(corner[1] + PI / 2 * i / steps) * r)
	return points


## A slanted band across `rect` at progress t (0 = off the left, 1 = off the right).
static func sweep_band(rect: Rect2, t: float, width_ratio := 0.18) -> PackedVector2Array:
	var w := rect.size.x * width_ratio
	var slant := rect.size.y * 0.6
	var x := rect.position.x + lerpf(-w - slant, rect.size.x + slant, t)
	var top := rect.position.y
	var bottom := rect.end.y
	return PackedVector2Array([Vector2(x + slant, top), Vector2(x + slant + w, top), Vector2(x + w, bottom), Vector2(x, bottom)])


## Draws `polygon` clipped to `clip`.
static func draw_clipped(ci: CanvasItem, polygon: PackedVector2Array, clip: PackedVector2Array, color: Color) -> void:
	for piece in Geometry2D.intersect_polygons(polygon, clip):
		if piece.size() >= 3:
			ci.draw_colored_polygon(piece, color)
