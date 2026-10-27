extends SceneTree
## Bakes the fantasy popup kit into PNGs under assets/ui/fantasy/:
##   godot --headless --path . -s res://tools/bake_fantasy_ui.gd
## Everything is drawn from signed distances, so every edge is anti-aliased. The
## art is laid out for nine-slicing: every curve, rivet and bevel sits inside the
## margins listed in MARGINS, and whatever lies between the margins either
## never changes along the stretch direction or repeats every TILE pixels, so
## the centre and the edges tile without a seam.

const OUT := "res://assets/ui/fantasy/"
## Pattern period of the frame: its centre is exactly one period wide and tall.
const TILE := 128
## The light comes from the top left (screen y points down).
const LIGHT := Vector2(-0.6, -0.8)

## Nine-slice margins (left, top, right, bottom) the scenes and theme must use.
const MARGINS := {
	"panel_frame": [64, 64, 64, 64],
	"ribbon": [72, 0, 72, 0],
	"button_gold": [32, 46, 32, 40],
	"button_blue": [32, 46, 32, 40],
}

const OUTLINE := Color("#1a120c")
const STONE := Color("#7d8696")
const GOLD_LIGHT := Color("#ffe27a")
const GOLD := Color("#ffb627")
const GOLD_DEEP := Color("#b86f00")
const GOLD_INK := Color("#4a2a00")
const WOOD := Color("#6b4226")

## Face colours of the text buttons: light (top), base, deep (bottom), lip, outline.
const BUTTONS := {
	"gold": [Color("#ffe27a"), Color("#ffb627"), Color("#e08600"), Color("#9a5a00"), Color("#4a2a00")],
	"blue": [Color("#86ccff"), Color("#3290f0"), Color("#1d5fbf"), Color("#123d80"), Color("#0b1f45")],
}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_save(_frame(), "panel_frame")
	_save(_ribbon(), "ribbon")
	for kind: String in BUTTONS:
		_save(_button(BUTTONS[kind], false), "button_" + kind)
		_save(_button(BUTTONS[kind], true), "button_%s_pressed" % kind)
	_save(_round(Color("#e8453a"), Color("#a3221a"), true, false), "close")
	_save(_round(Color("#e8453a"), Color("#a3221a"), true, true), "close_pressed")
	_save(_round(Color("#3f6b9e"), Color("#1d3557"), false, false), "hud_button")
	_save(_round(Color("#3f6b9e"), Color("#1d3557"), false, true), "hud_button_pressed")
	quit()


func _save(image: Image, file: String) -> void:
	var path := OUT + file + ".png"
	image.save_png(path)
	print("baked %s (%dx%d)" % [path, image.get_width(), image.get_height()])


# ---------- the pieces ----------

## 256 x 256: a dark outline, a bevelled stone band, a gold trim, rivets in the
## corners, and walnut planks inside with the rim's shadow on them.
func _frame() -> Image:
	var body := Rect2(4, 4, 248, 240)
	# The slab's thickness: a dark edge showing under the frame, like a heavy tile.
	var slab := Rect2(4, 12, 248, 240)
	var radius := 44.0
	var rivets := [Vector2(26, 26), Vector2(230, 26), Vector2(26, 222), Vector2(230, 222)]
	return _paint(256, 256, func(p: Vector2) -> Color:
		var out := _over(Color(0, 0, 0, 0), Color("#0d0907"), _cover(_box(p, slab, radius)))
		var depth := -_box(p, body, radius)
		var facing := _box_normal(p, body, radius).dot(LIGHT)

		var color := _planks(p, depth)
		color = _over(color, GOLD_INK, _cover(depth - 32.0))
		var u := clampf((depth - 25.0) / 6.0, 0.0, 1.0)
		var gold := GOLD_DEEP.lerp(GOLD_LIGHT, sin(u * PI))
		color = _over(color, _lit(gold, 1.0 + 0.3 * facing * cos(u * PI)), _cover(depth - 31.0))
		color = _over(color, GOLD_INK, _cover(depth - 25.0))
		color = _over(color, _stone(p, depth, facing), _cover(depth - 24.0))
		color = _over(color, OUTLINE, _cover(depth - 3.0))
		for rivet: Vector2 in rivets:
			color = _rivet(color, p, rivet, 8.0)
		return _over(out, color, _cover(-depth))
	)


## 320 x 104: a red banner with gold edges and swallowtail ends folded behind it.
func _ribbon() -> Image:
	var body := Rect2(44, 14, 232, 64)
	return _paint(320, 104, func(p: Vector2) -> Color:
		var out := Color(0, 0, 0, 0)
		# Mirror the right half onto the left: both tails are the same shape.
		var q := Vector2(minf(p.x, 320.0 - p.x), p.y)
		var tail := Rect2(2, 30, 60, 62)
		# The swallowtail notch, approximated as a horizontal distance.
		var notch := (q.x - (2.0 + 20.0 * (1.0 - absf(q.y - 61.0) / 31.0))) * 0.84
		var tail_sd := maxf(_box(q, tail, 3.0), -notch)
		var tail_color := Color("#8e1f17") if q.x < body.position.x else Color("#5e120c")
		out = _over(out, OUTLINE, _cover(tail_sd - 0.0))
		out = _over(out, tail_color, _cover(tail_sd + 2.5))

		var t := (p.y - body.position.y) / body.size.y
		var red := Color("#ec5a43").lerp(Color("#b02a1e"), t)
		var face := red
		var gold_band := absf(p.y - (body.position.y + 6.0)) < 3.5 or absf(p.y - (body.end.y - 6.0)) < 3.5
		if gold_band:
			face = GOLD.lerp(GOLD_LIGHT, 0.4) if p.y < body.get_center().y else GOLD_DEEP.lerp(GOLD, 0.5)
		elif p.y > body.position.y + 10.0 and p.y < body.position.y + 30.0:
			face = face.lerp(Color.WHITE, 0.16 * (1.0 - (p.y - body.position.y - 10.0) / 20.0))
		var body_sd := _box(p, body, 4.0)
		out = _over(out, OUTLINE, _cover(body_sd))
		return _over(out, face, _cover(body_sd + 2.5))
	)


## 160 x 100: a glossy candy slab on a darker lip. Pressed, the face sits lower
## on a shorter lip and is a touch darker.
func _button(colors: Array, pressed: bool) -> Image:
	var sink := 5.0 if pressed else 0.0
	var body := Rect2(3, 3 + sink, 154, 86)
	var lip := Rect2(3, 13, 154, 86)
	var radius := 28.0
	var dim := 0.88 if pressed else 1.0
	return _paint(160, 100, func(p: Vector2) -> Color:
		var shape := minf(_box(p, body, radius), _box(p, lip, radius))
		var out := _over(Color(0, 0, 0, 0), colors[4], _cover(shape))
		out = _over(out, colors[3], _cover(_box(p, lip.grow(-3.0), radius - 3.0)))
		var face_sd := _box(p, body.grow(-3.0), radius - 3.0)
		var t := clampf((p.y - body.position.y) / body.size.y, 0.0, 1.0)
		var face: Color = colors[0].lerp(colors[1], smoothstep(0.0, 0.5, t)).lerp(colors[2], smoothstep(0.5, 1.0, t))
		# A bright rim just inside the edge, strongest where the light hits.
		var rim := clampf(1.0 - (-face_sd) / 4.0, 0.0, 1.0) * maxf(0.0, _box_normal(p, body, radius).dot(LIGHT))
		face = _lit(face.lerp(Color.WHITE, 0.35 * rim), dim)
		out = _over(out, face, _cover(face_sd))
		# The gloss: a soft white pill over the top of the face.
		var gloss := Rect2(body.position.x + 12, body.position.y + 6, body.size.x - 24, 36)
		var fade := 1.0 - clampf((p.y - gloss.position.y) / gloss.size.y, 0.0, 1.0)
		return _over(out, Color(1, 1, 1, (0.2 if pressed else 0.38) * fade), _cover(_box(p, gloss, 18.0)))
	)


## A round button on a lip with a gold rim: the close button (with a white X) is
## 100 x 104, the HUD button (an empty face for an icon) is 120 x 124.
func _round(light: Color, deep: Color, close: bool, pressed: bool) -> Image:
	var w := 100 if close else 120
	var r := 42.0 if close else 52.0
	var center := Vector2(w / 2.0, r + 4.0)
	var dim := 0.85 if pressed else 1.0
	return _paint(w, w + 4, func(p: Vector2) -> Color:
		var lip_sd := p.distance_to(center + Vector2(0, 8)) - r
		var body_sd := p.distance_to(center) - r
		var out := _over(Color(0, 0, 0, 0), OUTLINE, _cover(minf(lip_sd, body_sd)))
		out = _over(out, _lit(GOLD_DEEP, 0.7), _cover(lip_sd + 3.0))
		# The gold rim, lit from the top left.
		var facing := (p - center).normalized().dot(LIGHT)
		var u := clampf((-body_sd - 3.0) / 7.0, 0.0, 1.0)
		out = _over(out, _lit(GOLD_DEEP.lerp(GOLD_LIGHT, sin(u * PI)), (1.0 + 0.3 * facing) * dim), _cover(body_sd + 3.0))
		out = _over(out, GOLD_INK, _cover(body_sd + 10.0))
		var lit_from := center + Vector2(-0.3, -0.4) * r
		var face := light.lerp(deep, clampf(p.distance_to(lit_from) / (r * 1.5), 0.0, 1.0))
		out = _over(out, _lit(face, dim), _cover(body_sd + 11.0))
		if close:
			var arm := r * 0.36
			var x_sd := minf(_segment(p, center + Vector2(-arm, -arm), center + Vector2(arm, arm)), _segment(p, center + Vector2(arm, -arm), center + Vector2(-arm, arm)))
			out = _over(out, Color(0.2, 0.02, 0.0, 0.85), _cover(x_sd - 8.0))
			out = _over(out, Color("#fff8ec"), _cover(x_sd - 5.0))
		var gloss := Rect2(center.x - r * 0.55, center.y - r * 0.78, r * 1.1, r * 0.6)
		var fade := 1.0 - clampf((p.y - gloss.position.y) / gloss.size.y, 0.0, 1.0)
		return _over(out, Color(1, 1, 1, (0.18 if pressed else 0.32) * fade), _cover(_box(p, gloss, r * 0.3)))
	)


# ---------- materials ----------

## Grey stone with grain and hairline cracks, bevelled: its outer half faces
## out and catches the light, its inner half faces in.
func _stone(p: Vector2, depth: float, facing: float) -> Color:
	var grain := _noise(p, Vector2(16, 16), 1) * 0.6 + _noise(p, Vector2(8, 8), 2) * 0.4
	var color := _lit(STONE, 0.78 + 0.34 * grain)
	if absf(_noise(p, Vector2(32, 32), 5) - 0.5) < 0.025:
		color = _lit(color, 0.55)
	var slope := cos(clampf((depth - 3.0) / 21.0, 0.0, 1.0) * PI)
	return _lit(color, 1.0 + 0.38 * slope * facing)


## Horizontal walnut planks 32 px tall with long grain, staggered joints and
## the rim's shadow falling on them.
func _planks(p: Vector2, depth: float) -> Color:
	var row := floori(p.y / 32.0)
	var tone := 0.82 + 0.3 * _hash(posmod(row, TILE / 32), 0, 7)
	var grain := _noise(p, Vector2(32, 4), 3) * 0.7 + _noise(p, Vector2(64, 2), 4) * 0.3
	var color := _lit(WOOD, tone * (0.78 + 0.4 * grain))
	var across := fposmod(p.y, 32.0)
	var joint := fposmod(p.x - _hash(posmod(row, TILE / 32), 1, 9) * TILE, float(TILE))
	if across < 2.0 or joint < 2.0:
		color = _lit(color, 0.45)
	elif across < 3.5:
		color = _lit(color, 1.22)
	return _lit(color, lerpf(0.42, 1.0, clampf((depth - 32.0) / 16.0, 0.0, 1.0)))


## A domed gold rivet with a dark ring and a highlight towards the light.
func _rivet(under: Color, p: Vector2, center: Vector2, r: float) -> Color:
	var sd := p.distance_to(center) - r
	var shine := 1.0 - clampf(p.distance_to(center + LIGHT * r * 0.4) / (r * 1.3), 0.0, 1.0)
	var color := _over(under, GOLD_INK, _cover(sd))
	return _over(color, GOLD_DEEP.lerp(GOLD_LIGHT, shine), _cover(sd + 1.5))


# ---------- drawing helpers ----------

func _paint(w: int, h: int, shade: Callable) -> Image:
	var image := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			image.set_pixel(x, y, shade.call(Vector2(x + 0.5, y + 0.5)))
	return image


## How much of a pixel lies inside a shape, from its signed distance (negative
## inside). For "depth below b" pass depth - b.
static func _cover(sd: float) -> float:
	return clampf(0.5 - sd, 0.0, 1.0)


static func _over(under: Color, color: Color, coverage: float) -> Color:
	return under.blend(Color(color, color.a * coverage))


## Brightens (above 1) or darkens (below 1) without touching alpha.
static func _lit(color: Color, k: float) -> Color:
	return Color(color.r * k, color.g * k, color.b * k, color.a)


## Signed distance to a rounded rectangle.
static func _box(p: Vector2, rect: Rect2, radius: float) -> float:
	var q := (p - rect.get_center()).abs() - rect.size / 2.0 + Vector2(radius, radius)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - radius


static func _box_normal(p: Vector2, rect: Rect2, radius: float) -> Vector2:
	var dx := _box(p + Vector2(0.5, 0), rect, radius) - _box(p - Vector2(0.5, 0), rect, radius)
	var dy := _box(p + Vector2(0, 0.5), rect, radius) - _box(p - Vector2(0, 0.5), rect, radius)
	return Vector2(dx, dy).normalized()


static func _segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	var pa := p - a
	var ba := b - a
	return (pa - ba * clampf(pa.dot(ba) / ba.dot(ba), 0.0, 1.0)).length()


static func _hash(x: int, y: int, salt: int) -> float:
	var n := sin(x * 127.1 + y * 311.7 + salt * 74.7) * 43758.5453
	return n - floorf(n)


## Smooth value noise in 0..1 that repeats every TILE pixels on both axes;
## `cell` must divide TILE.
static func _noise(p: Vector2, cell: Vector2, salt: int) -> float:
	var cells := Vector2i(int(TILE / cell.x), int(TILE / cell.y))
	var g := p / cell
	var i := Vector2i(floori(g.x), floori(g.y))
	var f := g - Vector2(i)
	f = f * f * (Vector2(3, 3) - f * 2.0)
	var x0 := posmod(i.x, cells.x)
	var x1 := posmod(i.x + 1, cells.x)
	var y0 := posmod(i.y, cells.y)
	var y1 := posmod(i.y + 1, cells.y)
	return lerpf(
		lerpf(_hash(x0, y0, salt), _hash(x1, y0, salt), f.x),
		lerpf(_hash(x0, y1, salt), _hash(x1, y1, salt), f.x), f.y,
	)
