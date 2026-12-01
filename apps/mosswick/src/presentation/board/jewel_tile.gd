class_name JewelTile
## A glass jewel tile (the gem themes): a dark rim, a bevel lit from the top
## left, a face that deepens towards the bottom, a glow inside, slow ripples
## of light like water in glass, a gloss and a four-point glint.


static func draw(ci: CanvasItem, face: Rect2, radius: float, colour: Color, dimmed: bool, time: float, seed_value: int) -> void:
	var s := face.size.x
	var light := 0.45 if dimmed else 1.0
	Smooth.rounded_rect(ci, face, radius, colour.darkened(0.6))
	var inner := face.grow(-s * 0.06)
	var bevel := s * 0.028
	Smooth.rounded_rect(ci, Rect2(inner.position - Vector2(bevel, bevel), inner.size), radius * 0.85, colour.lightened(0.42))
	Smooth.rounded_rect(ci, Rect2(inner.position + Vector2(bevel, bevel), inner.size), radius * 0.85, colour.darkened(0.4))
	gradient_rect(ci, inner, radius * 0.8, colour.lightened(0.1), colour.darkened(0.28))
	# Light from inside the glass.
	var c := inner.get_center() + Vector2(0, -s * 0.03)
	Smooth.ellipse(ci, c, Vector2(s * 0.36, s * 0.32), Color(colour.lightened(0.3), 0.3 * light))
	Smooth.ellipse(ci, c, Vector2(s * 0.25, s * 0.22), Color(colour.lightened(0.5), 0.3 * light))
	Smooth.ellipse(ci, c, Vector2(s * 0.13, s * 0.11), Color(colour.lightened(0.7), 0.3 * light))
	ripples(ci, inner, s, light, time, seed_value)
	Smooth.ellipse(ci, inner.position + inner.size * Vector2(0.5, 0.17), Vector2(inner.size.x * 0.36, inner.size.y * 0.08), Color(1, 1, 1, 0.2 * light))
	_glint(ci, inner.position + inner.size * Vector2(0.2, 0.2), s * 0.075, Color(1, 1, 1, 0.85 * light))


## Slow ripples of light, like water in glass, drifting down through the
## tile; each tile out of step with its neighbours (`seed_value`).
static func ripples(ci: CanvasItem, inner: Rect2, s: float, light: float, time: float, seed_value: int) -> void:
	for k in 2:
		var share := fposmod(0.3 + 0.5 * k + time * 0.04 + seed_value * 0.13, 1.0)
		var y := inner.position.y + inner.size.y * share
		var phase := seed_value * 1.7 + k * 2.1 + time * 0.8
		var points := PackedVector2Array()
		for i in 7:
			var t := i / 6.0
			points.append(Vector2(inner.position.x + inner.size.x * (0.1 + 0.8 * t), y + sin(t * 5.0 + phase) * s * 0.035))
		ci.draw_polyline(points, Color(1, 1, 1, 0.14 * light * sin(PI * share)), maxf(1.5, s * 0.028), true)


## A rounded rectangle shaded from `top` to `bottom`, with a smooth edge.
static func gradient_rect(ci: CanvasItem, rect: Rect2, radius: float, top: Color, bottom: Color) -> void:
	radius = minf(radius, minf(rect.size.x, rect.size.y) / 2.0)
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var centres := [rect.position + Vector2(radius, radius), Vector2(rect.end.x - radius, rect.position.y + radius), rect.end - Vector2(radius, radius), Vector2(rect.position.x + radius, rect.end.y - radius)]
	for corner in 4:
		for i in 7:
			var point: Vector2 = centres[corner] + Vector2.from_angle(PI + corner * PI / 2.0 + PI / 2.0 * i / 6.0) * radius
			points.append(point)
			colours.append(top.lerp(bottom, clampf((point.y - rect.position.y) / rect.size.y, 0.0, 1.0)))
	ci.draw_polygon(points, colours)
	var edge := points.duplicate()
	edge.append(points[0])
	var edge_colours := colours.duplicate()
	edge_colours.append(colours[0])
	ci.draw_polyline_colors(edge, edge_colours, 1.0, true)


static func _glint(ci: CanvasItem, c: Vector2, r: float, colour: Color) -> void:
	var points := PackedVector2Array()
	for i in 8:
		points.append(c + Vector2.from_angle(i * PI / 4.0 - PI / 2.0) * (r if i % 2 == 0 else r * 0.22))
	Smooth.polygon(ci, points, colour)
