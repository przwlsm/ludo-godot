class_name Textures
## Small gradient textures built once and shared. Drawn scaled with bilinear
## filtering, they give perfectly smooth discs, soft shadows and glows.

static var _cache := {}


## A white disc whose edge fades over the outer few percent: a smooth circle.
static func disc() -> Texture2D:
	return _radial("disc", [0.0, 0.93, 1.0], [Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])


## White in the middle fading to nothing: shadows, highlights and glows.
static func soft() -> Texture2D:
	return _radial("soft", [0.0, 0.35, 1.0], [Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])


## A ring-lit disc: bright centre, darker rim, smooth edge. Tint it with modulate.
static func dome() -> Texture2D:
	return _radial(
		"dome", [0.0, 0.62, 0.9, 1.0],
		[Color(1, 1, 1), Color(0.93, 0.93, 0.93), Color(0.72, 0.72, 0.72), Color(0.68, 0.68, 0.68, 0)],
	)


static func _radial(key: String, offsets: Array, colors: Array) -> Texture2D:
	if _cache.has(key):
		return _cache[key]
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(offsets)
	gradient.colors = PackedColorArray(colors)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	_cache[key] = texture
	return texture


## Draws `texture` centred on `center` with radius `radius` (an ellipse when the
## radius is a Vector2).
static func draw_at(ci: CanvasItem, texture: Texture2D, center: Vector2, radius: Variant, tint := Color.WHITE) -> void:
	var r: Vector2 = radius if radius is Vector2 else Vector2(radius, radius)
	ci.draw_texture_rect(texture, Rect2(center - r, r * 2.0), false, tint)
