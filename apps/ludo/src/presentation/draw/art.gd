class_name Art
## The rendered 3D art in assets/art/: the lobby's hero shot, the game-mode
## pictures and the player portraits. tools/render_art.gd makes them; this
## loads each once and shares it.

const DIR := "res://assets/art/"

static var _cache := {}


## The picture called `name`, or null when there is none.
static func texture(name: String) -> Texture2D:
	if not _cache.has(name):
		var path := DIR + name + (".jpg" if name == "lobby_hero" else ".png")
		_cache[name] = load(path) if ResourceLoader.exists(path) else null
	return _cache[name]


static func has(name: String) -> bool:
	return texture(name) != null


## The portrait for a seat colour ("RED", "BLUE", ...); yours wears a crown.
static func portrait(seat: String, you := false) -> Texture2D:
	return texture("avatar_you" if you else "avatar_" + seat.to_lower())


## Draws a round portrait at `center` in a thin ring (white, or `ring`).
static func paint_portrait(ci: CanvasItem, portrait_texture: Texture2D, center: Vector2, radius: float, ring := Color(1, 1, 1, 0.9)) -> void:
	Smooth.circle(ci, center, radius, ring)
	var inner := radius - 3.0
	if portrait_texture != null:
		ci.draw_texture_rect(portrait_texture, Rect2(center - Vector2(inner, inner), Vector2(inner, inner) * 2.0), false)
