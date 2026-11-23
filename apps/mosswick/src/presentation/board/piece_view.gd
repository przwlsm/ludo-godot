class_name PieceView
extends Control
## One puzzle piece (a red panda by default) that feels alive: it pops in with
## a squash, breathes, blinks now and then, wags its tail, wiggles with a
## worried face on a rule break and jumps for joy when the puzzle is solved.
## All idle motion stops when the player asks for reduced motion.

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


## Pops up out of the tile.
func appear() -> void:
	if not _calm:
		return
	_squash = Vector2(0.2, 0.2)
	var tween := create_tween()
	tween.tween_method(_set_squash, Vector2(0.2, 0.2), Vector2(1.18, 0.86), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(_set_squash, Vector2(1.18, 0.86), Vector2(0.92, 1.08), 0.1)
	tween.tween_method(_set_squash, Vector2(0.92, 1.08), Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	mood = "hi"
	tween.tween_interval(0.5)
	tween.tween_callback(_settle)


## Shrinks back into the tile, then frees itself.
func vanish() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _calm:
		queue_free()
		return
	var tween := create_tween()
	tween.tween_method(_set_squash, _squash, Vector2(1.15, 0.7), 0.07)
	tween.tween_method(_set_squash, Vector2(1.15, 0.7), Vector2(0.05, 0.05), 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(queue_free)


## A rule break: a worried face and a little shake.
func worry(on: bool) -> void:
	mood = "hmm" if on else "calm"
	if on and _calm:
		var tween := create_tween()
		for i in 4:
			tween.tween_property(self, "rotation", 0.14 * (1 if i % 2 == 0 else -1), 0.05)
		tween.tween_property(self, "rotation", 0.0, 0.08)


## Jumps with joy after `delay`.
func cheer(delay := 0.0) -> void:
	mood = "yay"
	if not _calm:
		return
	var tween := create_tween()
	tween.tween_interval(delay)
	tween.tween_method(_set_squash, Vector2.ONE, Vector2(1.15, 0.85), 0.08)
	tween.tween_method(_set_lift, 0.0, 1.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_method(_set_squash, Vector2(1.15, 0.85), Vector2(0.9, 1.12), 0.2)
	tween.tween_method(_set_lift, 1.0, 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_method(_set_squash, Vector2(0.9, 1.12), Vector2.ONE, 0.2)
	tween.tween_method(_set_squash, Vector2(1.1, 0.9), Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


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


func _settle() -> void:
	if mood == "hi":
		mood = "calm"


func _set_squash(value: Vector2) -> void:
	_squash = value
	queue_redraw()


func _set_lift(value: float) -> void:
	_lift = value
	queue_redraw()
