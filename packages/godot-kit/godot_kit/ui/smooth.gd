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
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	box.corner_detail = 12
	box.anti_aliasing = true
	if border > 0.0:
		box.set_border_width_all(int(border))
		box.border_color = border_color
	ci.draw_style_box(box, rect)


## A soft glow around a rounded rectangle: rings that fade outwards.
static func glow(ci: CanvasItem, rect: Rect2, radius: float, color: Color, spread: float) -> void:
	var rings := 6
	for i in rings:
		var t := float(i + 1) / rings
		var box := StyleBoxFlat.new()
		box.draw_center = false
		box.set_corner_radius_all(int(radius + spread * t))
		box.corner_detail = 12
		box.set_border_width_all(maxi(2, int(spread / rings) + 1))
		box.border_color = Color(color, color.a * pow(1.0 - t, 1.6) * 0.9)
		box.anti_aliasing = true
		ci.draw_style_box(box, rect.grow(spread * t))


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
