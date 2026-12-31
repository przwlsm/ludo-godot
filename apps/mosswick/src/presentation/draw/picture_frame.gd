class_name PictureFrame
## Rounds the corners of a picture that fills its control: the corners are
## covered in the colour behind it, then a hairline edge goes on top. Far
## cheaper on phones than clipping the picture to a mask.


static func draw(ci: CanvasItem, size: Vector2, radius: float, behind: Color, edge: Color) -> void:
	for corner in 4:
		var turn := PI + corner * PI / 2.0
		var tip := Vector2(size.x if corner in [1, 2] else 0.0, size.y if corner in [2, 3] else 0.0)
		var centre := tip + Vector2(-radius if tip.x > 0.0 else radius, -radius if tip.y > 0.0 else radius)
		var points := PackedVector2Array([tip])
		for i in 9:
			points.append(centre + Vector2.from_angle(turn + i * PI / 16.0) * radius)
		ci.draw_colored_polygon(points, behind)
	Smooth.rounded_rect(ci, Rect2(Vector2.ZERO, size), radius, Color.TRANSPARENT, 2.0, edge)
