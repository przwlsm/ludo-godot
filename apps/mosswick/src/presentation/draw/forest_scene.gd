class_name ForestScene
extends Control
## The living night forest behind the Firefly Forest theme. The painting
## (Painted Skin) fills any screen shape, never stretched, and comes alive:
## a slow drift and zoom, wind in the vines and ferns (forest_sway shader), a
## shaft of light breathing from the top, glows pulsing on the painted
## mushrooms and crystals, spores rising from them, crystal glints, fireflies
## that wander and blink, and slow bokeh. Without a painting it is a deep
## teal gloom with the same lights. Looks only: its own random numbers, never
## game logic. Reduced motion keeps one still frame.

const SWAY := preload("res://src/presentation/draw/forest_sway.gdshader")
const TOP := Color("#103C46")
const BOTTOM := Color("#041418")
const FIREFLIES := 42
const BOKEH := 14
const SPORES := 28
const FLY_COLOURS := [Color("#F6F7A6"), Color("#C2FFD6"), Color("#FFE08A")]
## Seconds for one slow zoom in and out of the painting.
const DRIFT_SECONDS := 26.0

## A screen backdrop covers the whole window, past the screen's own column
## (tablets, the web); a preview (page false) fills only itself.
var page := false

var _rng := RandomNumberGenerator.new()
var _time := 0.0
var _still := false
var _flies: Array[Dictionary] = []
var _bokeh: Array[Dictionary] = []
var _spores: Array[Dictionary] = []
var _painting: Texture2D
var _lights: Array = []
var _glints := PackedVector2Array()
## Paints the picture behind this node, through the wind shader.
var _canvas: Control
var _view := Vector2.ZERO
var _offset := Vector2.ZERO
## Where the middle copy of the painting sits (view coordinates, before the drift).
var _picture := Rect2()


## `lights` [[Vector2, radius, Color]] and `glints` are spots on the painting
## (fractions of it), from the theme.
func _init(painting: Texture2D = null, lights: Array = [], glints := PackedVector2Array()) -> void:
	_painting = painting
	_lights = lights
	_glints = glints
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rng.seed = 20261129  # the same forest every time it opens
	for i in FIREFLIES:
		_flies.append({
			"home": Vector2(_rng.randf(), _rng.randf_range(0.05, 0.95)),
			"orbit": Vector2(_rng.randf_range(40.0, 140.0), _rng.randf_range(24.0, 90.0)),
			"speed": _rng.randf_range(0.35, 0.9), "blink": _rng.randf_range(1.0, 2.8),
			"phase": _rng.randf() * TAU, "colour": FLY_COLOURS[_rng.randi() % FLY_COLOURS.size()],
		})
	for i in BOKEH:
		_bokeh.append({
			"p": Vector2(_rng.randf(), _rng.randf()), "r": _rng.randf_range(12.0, 34.0),
			"rise": _rng.randf_range(0.004, 0.012), "phase": _rng.randf() * TAU,
			"colour": Color("#4FD8C0") if _rng.randf() < 0.6 else Color("#E8D27A"),
		})
	for i in SPORES:
		_spores.append(_new_spore(_rng.randf()))
	if painting != null:
		_canvas = Control.new()
		_canvas.show_behind_parent = true
		_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var wind := ShaderMaterial.new()
		wind.shader = SWAY
		_canvas.material = wind
		_canvas.draw.connect(_paint)
		add_child(_canvas)
	resized.connect(queue_redraw)


func _ready() -> void:
	_still = UiFeedback.reduced_motion()
	set_process(not _still)
	if _canvas != null:
		(_canvas.material as ShaderMaterial).set_shader_parameter("strength", 0.0 if _still else 1.0)


func _process(delta: float) -> void:
	_time += delta
	for spore in _spores:
		spore.age += delta
		if spore.age >= spore.life:
			spore.merge(_new_spore(0.0), true)
	queue_redraw()
	if _canvas != null:
		_canvas.queue_redraw()


## Sizes follow the scene's width (720 is a phone screen), so the same
## forest works full screen and in a small Market preview.
func _k() -> float:
	return clampf(minf(_view.x, _view.y * 0.56) / 720.0, 0.3, 2.0)


## Where to draw, in this control's coordinates: the whole window for a page.
func _area() -> Rect2:
	if page and is_inside_tree():
		_offset = -get_global_rect().position
		return Rect2(_offset, get_viewport_rect().size)
	_offset = Vector2.ZERO
	return Rect2(Vector2.ZERO, size)


## The slow drift: a gentle zoom in and out around the middle, swaying a touch.
func _drift() -> Transform2D:
	var zoom := 1.0 + 0.035 * (0.5 - 0.5 * cos(_time * TAU / DRIFT_SECONDS))
	var middle := _view / 2.0
	var sway := Vector2(sin(_time * TAU / (DRIFT_SECONDS * 1.6)) * _view.x * 0.008, 0)
	return Transform2D(0.0, Vector2(zoom, zoom), 0.0, _offset + middle - middle * zoom + sway)


func _draw() -> void:
	var area := _area()
	_view = area.size
	if _view.x <= 0.0:
		return
	if _painting == null:
		draw_set_transform(_offset)
		draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(_view.x, 0), _view, Vector2(0, _view.y)]), PackedColorArray([TOP, TOP, BOTTOM, BOTTOM]))
	else:
		_place_picture()
	draw_set_transform(_offset)
	var x0 := _picture.position.x
	if _painting != null and x0 > 0.0:
		# The mirrored copies on a wide screen sit a little darker.
		draw_rect(Rect2(0, 0, x0, _view.y), Color(0, 0.03, 0.04, 0.3))
		draw_rect(Rect2(x0 + _picture.size.x, 0, _view.x - x0 - _picture.size.x, _view.y), Color(0, 0.03, 0.04, 0.3))
	_draw_rays()
	draw_set_transform_matrix(_drift())
	if _painting != null:
		PaintedLife.glows(self, _picture, _lights, _time)
		_draw_spores()
		PaintedLife.glints(self, _picture, _glints, _time, 14.0 * _k())
	draw_set_transform(_offset)
	_draw_bokeh()
	_draw_fireflies()


# ---------- the painting ----------

## A page: the middle copy fills the height (or the width, on a tall
## screen). A preview: the painting covers the window, showing its glowing
## floor (a wide window shows a band of it, not mirrored copies).
func _place_picture() -> void:
	var picture := Vector2(_painting.get_size())
	var fit := _view.y / picture.y
	if not page or _view.x / _view.y <= picture.x / picture.y:
		fit = maxf(fit, _view.x / picture.x)
	var shown := picture * fit
	var y := (_view.y - shown.y) / 2.0
	if not page:
		y = clampf(_view.y * 0.5 - shown.y * 0.72, _view.y - shown.y, 0.0)
	_picture = Rect2(Vector2((_view.x - shown.x) / 2.0, y), shown)


## Drawn on the canvas behind (only pictures: its wind shader replaces the
## colour): the painting, and on a screen wider than it, mirrored copies left
## and right so the edges meet.
func _paint() -> void:
	if _view.x <= 0.0:
		return
	var drift := _drift()
	var shown := _picture.size
	_canvas.draw_set_transform_matrix(drift)
	_canvas.draw_texture_rect(_painting, _picture, false)
	var x0 := _picture.position.x
	var copies := int(ceil(x0 / shown.x)) + 1 if x0 > 0.0 else 0
	for k in range(1, copies + 1):
		for side: float in [-1.0, 1.0]:
			var left := x0 + side * k * shown.x
			if k % 2 == 1:
				# Flipped about its own middle.
				_canvas.draw_set_transform_matrix(drift * Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2(left + shown.x, _picture.position.y)))
				_canvas.draw_texture_rect(_painting, Rect2(Vector2.ZERO, shown), false)
				_canvas.draw_set_transform_matrix(drift)
			else:
				_canvas.draw_texture_rect(_painting, Rect2(Vector2(left, _picture.position.y), shown), false)


# ---------- the living layer ----------

## Soft shafts of light falling from the top right, slowly breathing.
func _draw_rays() -> void:
	for i in 3:
		var breath := 0.5 + 0.5 * sin(_time * 0.35 + i * 2.1)
		var top_x := _view.x * (0.7 + 0.1 * i) + sin(_time * 0.12 + i) * _view.x * 0.02
		var top_w := _view.x * (0.05 + 0.02 * i)
		var foot := Vector2(top_x - _view.x * 0.32, _view.y * 0.62)
		var glow := Color(0.7, 1.0, 0.92, 0.06 + 0.08 * breath)
		draw_polygon(
			PackedVector2Array([Vector2(top_x - top_w, 0), Vector2(top_x + top_w, 0), foot + Vector2(top_w * 3.0, 0), foot - Vector2(top_w * 3.0, 0)]),
			PackedColorArray([glow, glow, Color(glow, 0.0), Color(glow, 0.0)]))


func _new_spore(age_share: float) -> Dictionary:
	var source := Vector2(_rng.randf(), _rng.randf_range(0.75, 0.98))
	var colour := Color("#C9FFE9")
	if not _lights.is_empty():
		var light: Array = _lights[_rng.randi() % _lights.size()]
		source = light[0] + Vector2(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.5, 0.2)) * light[1] * 0.5
		colour = (light[2] as Color).lightened(0.35)
	var life := _rng.randf_range(4.0, 8.0)
	return {"from": source, "age": life * age_share, "life": life, "rise": _rng.randf_range(0.03, 0.07), "r": _rng.randf_range(2.0, 4.5), "phase": _rng.randf() * TAU, "colour": colour}


## Spores drifting up from the glowing mushrooms, swaying, fading in and out.
func _draw_spores() -> void:
	for spore in _spores:
		var t: float = spore.age / spore.life
		var at := Vector2(spore.from.x + sin(spore.age * 1.4 + spore.phase) * 0.012, spore.from.y - spore.rise * spore.age)
		var point := _picture.position + at * _picture.size
		var fade := sin(t * PI)
		var colour: Color = spore.colour
		PaintedLife.glow(self, point, spore.r * 3.2 * _k(), Color(colour, 0.35 * fade))
		PaintedLife.glow(self, point, spore.r * _k(), Color(colour, 0.9 * fade))


func _draw_bokeh() -> void:
	for dot in _bokeh:
		var p := Vector2(dot.p.x + sin(_time * 0.2 + dot.phase) * 0.02, fposmod(dot.p.y - _time * dot.rise, 1.0)) * _view
		var pulse := 0.6 + 0.4 * sin(_time * 0.5 + dot.phase)
		PaintedLife.glow(self, p, dot.r * _k(), Color(dot.colour, 0.16 * pulse))


func _draw_fireflies() -> void:
	var k := _k()
	for fly in _flies:
		var t: float = _time * fly.speed + fly.phase
		var p: Vector2 = fly.home * _view + Vector2(sin(t) * fly.orbit.x, cos(t * 0.7 + fly.phase) * fly.orbit.y) * k
		var blink := pow(0.5 + 0.5 * sin(_time * fly.blink + fly.phase * 3.0), 2.0)
		var colour: Color = fly.colour
		PaintedLife.glow(self, p, 26.0 * k, Color(colour, 0.32 * blink))
		PaintedLife.glow(self, p, 7.0 * k, Color(colour.lightened(0.5), 0.4 + 0.6 * blink))
