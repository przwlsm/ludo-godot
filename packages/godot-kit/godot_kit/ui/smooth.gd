class_name Smooth
## Anti-aliased drawing for custom Controls. Godot 4.3's draw_circle and
## draw_colored_polygon leave hard pixel edges; these trace the same shape with
## a 1 px anti-aliased line in the same colour, so every edge comes out smooth.
## Rounded rectangles go through StyleBoxFlat, which anti-aliases by itself.


static func circle(ci: CanvasItem, center: Vector2, radius: float, color: Color) -> void:
	if radius <= 0.0:
		return
	polygon(ci, _circle_points(center, Vector2(radius, radius)), color)


static func ellipse(ci: CanvasItem, center: Vector2, radii: Vector2, color: Color) -> void:
	polygon(ci, _circle_points(center, radii), color)


static func ring(ci: CanvasItem, center: Vector2, radius: float, width: float, color: Color) -> void:
	ci.draw_arc(center, radius, 0.0, TAU, _segments(radius), color, width, true)


static func polygon(ci: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	# A shape squashed flat (an animating wing, say) has nothing to fill.
	var area := 0.0
	for i in points.size():
		area += points[i].cross(points[(i + 1) % points.size()])
	if absf(area) < 0.5:
		return
	ci.draw_colored_polygon(points, color)
	var outline := points.duplicate()
	outline.append(points[0])
	# A translucent outline would double up over the fill, so soften it.
	var edge := color if color.a >= 0.99 else Color(color, color.a * 0.5)
	ci.draw_polyline(outline, edge, 1.0, true)


static func line(ci: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	ci.draw_polyline(points, color, width, true)
	# Round caps, so thick strokes end softly.
	for point in [points[0], points[points.size() - 1]]:
		circle(ci, point, width / 2.0, color)


static func rounded_rect(
	ci: CanvasItem, rect: Rect2, radius: float, color: Color,
	border := 0.0, border_color := Color.TRANSPARENT,
) -> void:
	ci.draw_style_box(_box(color, int(radius), int(border) if border > 0.0 else 0, border_color, true), rect)


## A soft glow around a rounded rectangle: rings that fade outwards.
static func glow(ci: CanvasItem, rect: Rect2, radius: float, color: Color, spread: float) -> void:
	var rings := 6
	for i in rings:
		var t := float(i + 1) / rings
		var ring := Color(color, color.a * pow(1.0 - t, 1.6) * 0.9)
		var box := _box(Color.TRANSPARENT, int(radius + spread * t), maxi(2, int(spread / rings) + 1), ring, false)
		ci.draw_style_box(box, rect.grow(spread * t))


## Style boxes are reused between frames: animated widgets draw the same
## shapes every frame, and a new StyleBoxFlat each time is costly. The cache
## starts over when it fills (animated colours make many keys).
const _BOX_CACHE_LIMIT := 512
static var _boxes := {}


static func _box(color: Color, radius: int, border: int, border_color: Color, center: bool) -> StyleBoxFlat:
	var key := [color, radius, border, border_color if border > 0 else Color.TRANSPARENT, center]
	var box: StyleBoxFlat = _boxes.get(key)
	if box != null:
		return box
	if _boxes.size() >= _BOX_CACHE_LIMIT:
		_boxes.clear()
	box = StyleBoxFlat.new()
	box.draw_center = center
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.corner_detail = 12
	box.anti_aliasing = true
	if border > 0:
		box.set_border_width_all(border)
		box.border_color = border_color
	_boxes[key] = box
	return box


static func star(center: Vector2, outer: float, inner_ratio := 0.45, rotation := -PI / 2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		var radius := outer if i % 2 == 0 else outer * inner_ratio
		var angle := rotation + i * PI / 5
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points


static func _segments(radius: float) -> int:
	return clampi(int(radius * 0.9), 20, 72)


static func _circle_points(center: Vector2, radii: Vector2) -> PackedVector2Array:
	var count := _segments(maxf(radii.x, radii.y))
	var points := PackedVector2Array()
	points.resize(count)
	for i in count:
		var angle := TAU * i / count
		points[i] = center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y)
	return points
