class_name MapStage
extends VBoxContainer
## The stage of a district map (Figma "Observatory Hill"): the district's
## painting across the top, melting into a sky that runs down behind the level
## trail, with twinkling stars and rounded bottom corners. Children stack on
## it: the screen fills `hero` (over the painting) and adds the trail below.
## A clear sky (alpha 0) and no painting give a bare stage, for a map whose
## painting hangs behind the whole screen instead.

const CORNER := 72.0
const STARS := 46

## The area over the painting, with side gutters.
var hero: MarginContainer

var _picture: Texture2D
var _focus := 0.5
var _top: Color
var _bottom: Color
var _haze: Color
var _hero_height: float
var _stars: Array[Vector4] = []  # x 0..1, y 0..1, radius, phase
var _time := 0.0


## `focus` is where the painting's point of interest sits (0 top, 1 bottom);
## `haze` is the page colour the painting's top fades into.
func _init(picture: Texture2D, sky_top: Color, sky_bottom: Color, hero_height := 600.0, focus := 0.5, haze := Palette.PAGE) -> void:
	_picture = picture
	_top = sky_top
	_bottom = sky_bottom
	_hero_height = hero_height
	_focus = clampf(focus, 0.0, 1.0)
	_haze = haze
	mouse_filter = Control.MOUSE_FILTER_PASS
	add_theme_constant_override("separation", 0)
	hero = MarginContainer.new()
	hero.custom_minimum_size = Vector2(0, hero_height)
	for side in ["left", "right"]:
		hero.add_theme_constant_override("margin_" + side, int(Palette.GUTTER))
	add_child(hero)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242  # the same sky every visit
	for i in STARS:
		_stars.append(Vector4(rng.randf(), rng.randf(), rng.randf_range(1.4, 3.4), rng.randf() * TAU))


func _ready() -> void:
	set_process(not UiFeedback.reduced_motion() and _top.a > 0.0)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w <= 0.0 or h <= 0.0 or (_picture == null and _top.a <= 0.0):
		return
	_draw_sky(w, h)
	if _picture != null:
		var tex := _picture.get_size()
		var scale := maxf(w / tex.x, _hero_height / tex.y)
		var src := Vector2(w, _hero_height) / scale
		var from := Vector2((tex.x - src.x) / 2.0, clampf(tex.y * _focus - src.y / 2.0, 0.0, tex.y - src.y))
		draw_texture_rect_region(_picture, Rect2(0, 0, w, _hero_height), Rect2(from, src))
	# The page's haze over the painting's top (the banner reads on it), and the
	# sky rising over its bottom, so painting and sky are one picture.
	_fade(0.0, _hero_height * 0.3, Color(_haze, 0.96), Color(_haze, 0.0), w)
	_fade(_hero_height * 0.55, _hero_height, Color(_top, 0.0), _top, w)
	var sky_from := _hero_height * 0.7
	for star in _stars:
		var at := Vector2(star.x * w, sky_from + star.y * (h - sky_from) * 0.7)
		var fade := 1.0 - star.y
		var twinkle := 0.55 + 0.45 * sin(_time * 1.3 + star.w)
		Smooth.circle(self, at, star.z * 2.4, Color(1, 0.96, 0.85, 0.05 * fade * twinkle))
		Smooth.circle(self, at, star.z, Color(1, 0.97, 0.88, 0.75 * fade * twinkle))


## The sky: shaded top to bottom in strips, the last ones narrowing into the
## rounded bottom corners, with a smooth rim along the curves.
func _draw_sky(w: float, h: float) -> void:
	var r := minf(CORNER, h / 2.0)
	var cuts := PackedFloat32Array([0.0, _hero_height])
	var y := _hero_height
	while y < h - r:
		y = minf(y + 80.0, h - r)
		cuts.append(y)
	for k in 12:
		cuts.append(h - r + r * (k + 1) / 12.0)
	for i in cuts.size() - 1:
		var y0 := cuts[i]
		var y1 := cuts[i + 1]
		if y1 <= y0:
			continue
		var in0 := _inset(y0, h, r)
		var in1 := _inset(y1, h, r)
		var c0 := _sky_at(y0, h)
		var c1 := _sky_at(y1, h)
		draw_polygon(
			PackedVector2Array([Vector2(in0, y0), Vector2(w - in0, y0), Vector2(w - in1, y1), Vector2(in1, y1)]),
			PackedColorArray([c0, c0, c1, c1]))
	for side: float in [-1.0, 1.0]:
		var arc := PackedVector2Array()
		var centre := Vector2(r if side < 0.0 else w - r, h - r)
		for k in 13:
			var a := lerpf(0.0, PI / 2.0, k / 12.0)
			arc.append(centre + Vector2(cos(a) * r * side, sin(a) * r))
		draw_polyline(arc, _bottom, 1.5, true)


## How far the sky's edge is pulled in at height y by a bottom corner.
func _inset(y: float, h: float, r: float) -> float:
	var dy := y - (h - r)
	if dy <= 0.0:
		return 0.0
	return r - sqrt(maxf(0.0, r * r - dy * dy))


func _sky_at(y: float, h: float) -> Color:
	var start := _hero_height
	if y <= start:
		return _top
	return _top.lerp(_bottom, clampf((y - start) / maxf(1.0, h - start), 0.0, 1.0))


func _fade(y0: float, y1: float, from: Color, to: Color, w: float) -> void:
	draw_polygon(
		PackedVector2Array([Vector2(0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0, y1)]),
		PackedColorArray([from, from, to, to]))
