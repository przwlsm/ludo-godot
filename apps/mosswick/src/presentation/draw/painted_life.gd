class_name PaintedLife
## Movement drawn over a Painted Skin picture, so the painting feels alive:
## glows that breathe where the painting has lights (runes, crystals,
## mushrooms), glints that flash on crystals, and a spark of light that runs
## around a gold rim. Spots come from the theme data as fractions of the
## picture, so they stay on the painted feature at any size. Every glow is one
## soft round picture, tinted: cheap enough for low-end phones.

static var _soft: Texture2D


## A white disc fading to clear at its edge (shared by every glow).
static func soft() -> Texture2D:
	if _soft == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 64
		texture.height = 64
		_soft = texture
	return _soft


## A soft glow of `radius` at `at`.
static func glow(ci: CanvasItem, at: Vector2, radius: float, colour: Color) -> void:
	ci.draw_texture_rect(soft(), Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2.0), false, colour)


## Breathing lights: each [Vector2 spot, float radius, Color] (fractions of
## `picture`, radius of its width) pulses at its own pace.
static func glows(ci: CanvasItem, picture: Rect2, lights: Array, time: float, strength := 1.0) -> void:
	for i in lights.size():
		var light: Array = lights[i]
		var pulse := 0.5 + 0.5 * sin(time * (0.9 + 0.13 * (i % 5)) + i * 1.9)
		var at: Vector2 = picture.position + light[0] * picture.size
		var radius: float = light[1] * picture.size.x
		var colour: Color = light[2]
		glow(ci, at, radius * (0.9 + 0.25 * pulse), Color(colour, (0.18 + 0.3 * pulse) * strength))
		glow(ci, at, radius * 0.35, Color(colour.lightened(0.4), (0.2 + 0.35 * pulse) * strength))


## Glints: now and then a crystal flashes a four-point star.
static func glints(ci: CanvasItem, picture: Rect2, spots: PackedVector2Array, time: float, size_px: float) -> void:
	for i in spots.size():
		var flash := pow(maxf(0.0, sin(time * 0.7 + i * 2.3)), 14.0)
		if flash < 0.03:
			continue
		var at := picture.position + spots[i] * picture.size
		glow(ci, at, size_px * 1.6 * flash, Color(0.8, 0.97, 1.0, 0.5 * flash))
		star(ci, at, size_px * flash, Color(1, 1, 1, flash))


static func star(ci: CanvasItem, at: Vector2, r: float, colour: Color) -> void:
	if r < 1.0:
		return
	var points := PackedVector2Array()
	for i in 8:
		points.append(at + Vector2.from_angle(i * PI / 4.0 - PI / 2.0) * (r if i % 2 == 0 else r * 0.2))
	Smooth.polygon(ci, points, colour)


## Two sparks of light chase each other around a rounded rectangle (a gold
## rim), each with a fading tail.
static func shimmer(ci: CanvasItem, rim: Rect2, radius: float, colour: Color, time: float, size_px: float) -> void:
	var perimeter := 2.0 * (rim.size.x + rim.size.y)
	for spark in 2:
		var head := fposmod(time * perimeter / 9.0 + spark * perimeter / 2.0, perimeter)
		for k in 7:
			var at := _on_rim(rim, radius, fposmod(head - k * size_px * 0.8, perimeter))
			var fade := 1.0 - k / 7.0
			glow(ci, at, size_px * (1.8 - k * 0.15), Color(colour, 0.5 * fade))
		var tip := _on_rim(rim, radius, head)
		glow(ci, tip, size_px * 0.7, Color(1, 0.97, 0.85, 0.9))


## A point `along` the edge of a rectangle, clockwise from its top-left,
## cutting the corners by `radius` so the spark follows a rounded rim.
static func _on_rim(rim: Rect2, radius: float, along: float) -> Vector2:
	var w := rim.size.x
	var h := rim.size.y
	var p: Vector2
	if along < w:
		p = rim.position + Vector2(along, 0)
	elif along < w + h:
		p = rim.position + Vector2(w, along - w)
	elif along < 2.0 * w + h:
		p = rim.position + Vector2(w - (along - w - h), h)
	else:
		p = rim.position + Vector2(0, h - (along - 2.0 * w - h))
	# Pull corner points in along the diagonal, roughly onto the rounded corner.
	var inner := rim.grow(-radius)
	var clamped := p.clamp(inner.position, inner.end)
	var away := p - clamped
	return clamped + (away.normalized() * radius if away.length() > radius else away)
