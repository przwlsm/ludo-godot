class_name Barnaby
extends Control
## Barnaby, the village owl who gives hints: a round owl in a green scarf,
## drawn in code until the illustrated portrait arrives. He bobs, blinks, and
## bounces when he talks.

var _time := 0.0
var _blink := 0.0
var _next_blink := 2.0
var _talk := 0.0
var _rng := RandomNumberGenerator.new()  # idle timing only
## A painted portrait (Painted Skin) shown instead of the owl drawn in code;
## it still bobs and bounces when he talks.
var portrait: Texture2D:
	set(value):
		portrait = value
		queue_redraw()


func _init(diameter := 132.0) -> void:
	custom_minimum_size = Vector2(diameter, diameter)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()


func _ready() -> void:
	set_process(not UiFeedback.reduced_motion())


## A happy bounce, as he starts to speak.
func talk() -> void:
	if UiFeedback.reduced_motion():
		return
	create_tween().tween_method(func(v: float) -> void:
		_talk = v
		queue_redraw(), 1.0, 0.0, 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_time += delta
	_next_blink -= delta
	_blink = maxf(0.0, _blink - delta)
	if _next_blink <= 0.0:
		_blink = 0.13
		_next_blink = _rng.randf_range(2.0, 5.0)
	queue_redraw()


func _draw() -> void:
	var s := minf(size.x, size.y)
	var bob := sin(_time * 2.0) * s * 0.015 - _talk * s * 0.06
	if portrait != null:
		var picture := Vector2(portrait.get_size())
		var shown := picture * minf(size.x / picture.x, size.y / picture.y) * (1.0 + _talk * 0.05)
		draw_texture_rect(portrait, Rect2(Vector2((size.x - shown.x) / 2.0, size.y - shown.y + bob), shown), false)
		return
	var c := Vector2(size.x / 2.0, size.y * 0.54 + bob)
	var body := Color("#9A6A45")
	var belly := Color("#F1DDBF")
	# Ear tufts, body, belly.
	for side: float in [-1.0, 1.0]:
		Smooth.polygon(self, PackedVector2Array([c + Vector2(side * s * 0.16, -s * 0.3), c + Vector2(side * s * 0.36, -s * 0.46), c + Vector2(side * s * 0.33, -s * 0.18)]), body.darkened(0.15))
	Smooth.circle(self, c + Vector2(0, s * 0.03), s * 0.4, body.darkened(0.2))
	Smooth.circle(self, c, s * 0.4, body)
	Smooth.ellipse(self, c + Vector2(0, s * 0.14), Vector2(s * 0.24, s * 0.22), belly)
	# Eyes: big discs, dark pupils, a shine; a blink squeezes them shut.
	for side: float in [-1.0, 1.0]:
		var eye := c + Vector2(side * s * 0.15, -s * 0.08)
		Smooth.circle(self, eye, s * 0.13, belly.lightened(0.4))
		if _blink > 0.0:
			Smooth.line(self, PackedVector2Array([eye - Vector2(s * 0.08, 0), eye + Vector2(s * 0.08, 0)]), Palette.INK, s * 0.03)
		else:
			Smooth.circle(self, eye + Vector2(side * s * 0.01, s * 0.01), s * 0.075, Palette.INK)
			Smooth.circle(self, eye + Vector2(-s * 0.025, -s * 0.03), s * 0.025, Color.WHITE)
	Smooth.polygon(self, PackedVector2Array([c + Vector2(-s * 0.045, s * 0.0), c + Vector2(s * 0.045, s * 0.0), c + Vector2(0, s * 0.08)]), Palette.HONEY)
	# Green knitted scarf with a hanging end.
	var scarf := Palette.LEAF
	Smooth.rounded_rect(self, Rect2(c + Vector2(-s * 0.33, s * 0.2), Vector2(s * 0.66, s * 0.11)), s * 0.05, scarf.darkened(0.1))
	Smooth.rounded_rect(self, Rect2(c + Vector2(s * 0.1, s * 0.26), Vector2(s * 0.11, s * 0.2)), s * 0.04, scarf)
