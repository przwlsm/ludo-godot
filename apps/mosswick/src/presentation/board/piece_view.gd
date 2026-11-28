class_name PieceView
extends Control
## One puzzle piece (a mosscap by default) that feels alive, with calm,
## clean motion: it grows up out of the tile with a soft puff of spores,
## breathes, blinks now and then, sways its sprout, gives a small shake on a
## rule break and a light lift when the puzzle is solved. All idle motion
## stops when the player asks for reduced motion.

const BLINK_MIN := 2.5
const BLINK_MAX := 6.0

var pieces: PieceSet
var district := "village"
var mood := "calm":
	set(value):
		mood = value
		queue_redraw()

var _time := 0.0
var _blink_in := 0.0
var _blinking := 0.0
var _squash := Vector2.ONE
var _lift := 0.0
var _rng := RandomNumberGenerator.new()  # idle timing only; never game logic
var _calm := true
## The spore puff: progress 0..1 (negative when none), and each spore's
## [sideways start, rise speed, size, sway phase].
var _spore := -1.0
var _spores: Array[PackedFloat32Array] = []
const SPORES := 7
const SPORE_COLOUR := Color(0.96, 0.98, 0.86)


func _init(p_pieces: PieceSet, p_district := "village") -> void:
	pieces = p_pieces
	district = p_district
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	_time = _rng.randf() * 10.0
	_blink_in = _rng.randf_range(BLINK_MIN, BLINK_MAX)


func _ready() -> void:
	_calm = not UiFeedback.reduced_motion()
	set_process(_calm)


func _process(delta: float) -> void:
	_time += delta
	_blink_in -= delta
	if _blinking > 0.0:
		_blinking -= delta
	elif _blink_in <= 0.0 and mood == "calm":
		_blinking = 0.14
		_blink_in = _rng.randf_range(BLINK_MIN, BLINK_MAX)
	queue_redraw()


## Grows up out of the tile and lets go a soft puff of spores.
func appear() -> void:
	if not _calm:
		return
	_squash = Vector2(0.8, 0.0)
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_method(_set_squash, Vector2(0.8, 0.0), Vector2(1.0, 1.03), 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(self, "modulate:a", 1.0, 0.16)
	tween.tween_method(_set_squash, Vector2(1.0, 1.03), Vector2.ONE, 0.16).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	puff(0.08)
	mood = "hi"
	tween.tween_interval(0.35)
	tween.tween_callback(_settle)


## Sinks back into the tile and fades, then frees itself.
func vanish() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _calm:
		queue_free()
		return
	var tween := create_tween()
	tween.tween_method(_set_squash, _squash, Vector2(0.85, 0.0), 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.18)
	tween.tween_callback(queue_free)


## A rule break: a worried face and a small, quick shake.
func worry(on: bool) -> void:
	mood = "hmm" if on else "calm"
	if on and _calm:
		var tween := create_tween()
		for i in 3:
			tween.tween_property(self, "rotation", 0.06 * (1 if i % 2 == 0 else -1), 0.045).set_trans(Tween.TRANS_SINE)
		tween.tween_property(self, "rotation", 0.0, 0.06).set_trans(Tween.TRANS_SINE)


## A light lift and a puff of spores after `delay`, for a solved puzzle.
func cheer(delay := 0.0) -> void:
	mood = "yay"
	if not _calm:
		return
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_method(_set_lift, 0.0, 0.45, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_method(_set_lift, 0.45, 0.0, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	puff(delay + 0.1)


## A few spores drift up from the foot and fade, after `delay`.
func puff(delay := 0.0) -> void:
	if not _calm:
		return
	_spores.clear()
	for i in SPORES:
		_spores.append(PackedFloat32Array([_rng.randf_range(-0.32, 0.32), _rng.randf_range(0.5, 1.0), _rng.randf_range(0.016, 0.03), _rng.randf() * TAU]))
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_method(_set_spore, 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void: _spore = -1.0)


func _draw() -> void:
	if pieces == null:
		return
	var s := minf(size.x, size.y)
	var breathe := 1.0 + (sin(_time * 2.4) * 0.025 if _calm else 0.0)
	var scale_v := Vector2(_squash.x / breathe, _squash.y * breathe)
	# Feet stay on the tile: scale around the bottom centre.
	var foot := Vector2(size.x / 2.0, size.y * 0.92)
	var lift := Vector2(0, -_lift * s * 0.35)
	var origin := foot + lift + (Vector2(-s / 2.0, -s * 0.92)) * scale_v
	var box := Rect2(origin, Vector2(s, s) * scale_v)
	if pieces.tail != null:
		var wag := sin(_time * 3.1) * 0.16 if _calm else 0.0
		var pivot := box.position + pieces.tail_pivot * box.size
		draw_set_transform(pivot, wag, Vector2.ONE)
		draw_texture_rect(pieces.tail, Rect2(box.position - pivot, box.size), false)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_texture_rect(pieces.body, box, false)
	var face := pieces.face("sleepy" if _blinking > 0.0 else mood)
	draw_texture_rect(face, box, false)
	var extra := pieces.accessory(district)
	if extra != null:
		draw_texture_rect(extra, box, false)
	if _spore >= 0.0:
		_draw_spores(s, foot)


func _draw_spores(s: float, foot: Vector2) -> void:
	var t := _spore
	var alpha := clampf(t * 6.0, 0.0, 1.0) * (1.0 - t) * 0.8
	for seed in _spores:
		var at := foot + Vector2(seed[0] * s + sin(seed[3] + t * 5.0) * s * 0.03, -s * 0.08 - t * seed[1] * s * 0.7)
		Smooth.circle(self, at, s * seed[2] * (1.0 - t * 0.4), Color(SPORE_COLOUR, alpha))


func _settle() -> void:
	if mood == "hi":
		mood = "calm"


func _set_spore(value: float) -> void:
	_spore = value
	queue_redraw()


func _set_squash(value: Vector2) -> void:
	_squash = value
	queue_redraw()


func _set_lift(value: float) -> void:
	_lift = value
	queue_redraw()
