class_name LevelPath
extends Control
## The trail of level nodes on a district map (Figma "Observatory Hill"),
## first level at the bottom, zig-zagging up the sky along a dotted path.
## DONE and PERFECT are cream coins in a gold rim with their stars ("Cleared"
## under them); CURRENT is a big gold ring with a CURRENT tag, gently bobbing;
## LOCKED is a faint disc with a lock and its number under it. The last node
## can be a summit (bigger, with a tower and a name), and a companion (a
## sleeping friend) can doze beside the current node. Nodes come in as data;
## taps on unlocked nodes go out as `node_pressed(index)`.

signal node_pressed(index: int)

enum { DONE, PERFECT, CURRENT, LOCKED }

const NODE := 94.0
const BIG := 168.0
const SUMMIT := 150.0
const FRIEND := 96.0
## Vertical room per node, so neighbours and their labels never overlap.
const STEP := 128.0
const TOP_ROOM := 150.0
const BOTTOM_ROOM := 112.0
## Where each node of a chapter sits across the width: a zig-zag in which
## neighbours are always at least a fifth of the width apart.
const LANES := [0.24, 0.5, 0.76, 0.52, 0.26, 0.5, 0.74, 0.46, 0.22, 0.64]

const GOLD := Color("#F0A848")
const GOLD_DARK := Color("#B8691F")
const COIN := Color("#FFF4E8")
const COIN_INK := Color("#5E3119")
const TAG := Color("#8A4A14")
const LOCK_FACE := Color(0.85, 0.75, 0.8, 0.72)
const LOCK_LIP := Color(0.45, 0.33, 0.4, 0.35)
const LOCK_INK := Color("#7C5E6C")
const SHADOW := Color(0.12, 0.08, 0.16, 0.55)

## The last node's name ("Observatory Summit"); empty: no summit.
var summit_name := ""
## Layers drawn inside the companion's disc (body, face, hat), bottom first.
var companion: Array[Texture2D] = []
var companion_name := ""
## Words under nodes, over the sky.
var label_color := Color.WHITE

var _numbers: Array = []
var _states: Array = []
var _stars: Array = []
var _time := 0.0
var _press := -1


## `nodes`: [[number, state, stars 0..3 (optional)], ...] from the first
## level to the last.
func _init(nodes: Array) -> void:
	for node: Array in nodes:
		_numbers.append(int(node[0]))
		_states.append(int(node[1]))
		_stars.append(clampi(int(node[2]), 0, 3) if node.size() > 2 else 0)
	custom_minimum_size = Vector2(0, maxi(0, nodes.size() - 1) * _step() + TOP_ROOM + BOTTOM_ROOM)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	set_process(not UiFeedback.reduced_motion())
	_speak()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## The index of the CURRENT node, or -1.
func current_index() -> int:
	return _states.find(CURRENT)


## Where node `i` sits: one step above the one before, in its lane.
func node_center(i: int) -> Vector2:
	return Vector2(size.x * _lane(i), size.y - BOTTOM_ROOM - i * _step())


## Layout a trail style may change: the room per node and each node's lane.
func _step() -> float:
	return STEP


func _lane(i: int) -> float:
	return LANES[i % LANES.size()]


func _is_summit(i: int) -> bool:
	return summit_name != "" and i == _numbers.size() - 1


func _radius(i: int) -> float:
	if _states[i] == CURRENT:
		return BIG / 2.0
	return (SUMMIT if _is_summit(i) else NODE) / 2.0


func _draw() -> void:
	_draw_ground()
	for i in _numbers.size():
		_draw_node(i)
	var current := current_index()
	if current >= 0 and not companion.is_empty():
		_draw_companion(node_center(current))


## What the nodes stand on: here a dotted trail between them.
func _draw_ground() -> void:
	for i in _numbers.size() - 1:
		_draw_trail(i)


## Round dots from one node's edge to the next: gold where the player has
## walked, faint ahead.
func _draw_trail(i: int) -> void:
	var a := node_center(i)
	var b := node_center(i + 1)
	var walked: bool = _states[i + 1] != LOCKED
	var color := GOLD if walked else Color(1, 1, 1, 0.42)
	var from := _radius(i) + 12.0
	var to := a.distance_to(b) - _radius(i + 1) - 12.0
	var d := from
	while d <= to:
		Smooth.circle(self, a.move_toward(b, d), 4.5 if walked else 3.6, color)
		d += 19.0


func _draw_node(i: int) -> void:
	var state: int = _states[i]
	var c := node_center(i)
	var sink := 5.0 if _press == i else 0.0
	if state == CURRENT:
		_draw_current(c, _numbers[i], sink)
	elif _is_summit(i):
		_draw_summit(c, i, sink)
	elif state == LOCKED:
		var r := NODE / 2.0
		Smooth.circle(self, c + Vector2(0, 6), r, LOCK_LIP)
		Smooth.circle(self, c, r, LOCK_FACE)
		Smooth.ring(self, c, r - 1.5, 2.0, Color(1, 1, 1, 0.35))
		Glyph.draw(self, "lock", Rect2(c - Vector2(19, 21), Vector2(38, 38)), LOCK_INK)
		_label(c + Vector2(0, r + 34), str(_numbers[i]), Fonts.TINY, Color(label_color, 0.85))
	else:
		_draw_coin(c + Vector2(0, sink), NODE / 2.0, _numbers[i], _stars[i])
		if state == PERFECT:
			var leaf := c + Vector2(NODE * 0.36, -NODE * 0.36 + sink)
			Smooth.circle(self, leaf, 17, Palette.LEAF)
			Glyph.draw(self, "leaf", Rect2(leaf - Vector2(12, 12), Vector2(24, 24)), Color.WHITE)
		_label(c + Vector2(0, NODE / 2.0 + 40), "Cleared", Fonts.TINY, label_color)


## A solved level: a cream coin in a gold rim on a darker lip, its number and
## its stars inside.
func _draw_coin(c: Vector2, r: float, number: int, stars: int) -> void:
	Smooth.circle(self, c + Vector2(0, 8), r, GOLD_DARK)
	Smooth.circle(self, c, r, GOLD)
	Smooth.circle(self, c, r - 6.0, COIN)
	Smooth.ellipse(self, c + Vector2(0, -r * 0.5), Vector2(r * 0.55, r * 0.2), Color(1, 1, 1, 0.5))
	_number(c + Vector2(0, -r * 0.14), number, 36, COIN_INK)
	for k in 3:
		var at := c + Vector2((k - 1) * 17.0, r * 0.46)
		Smooth.polygon(self, Smooth.star(at, 9.0), COIN_INK if k < stars else Color(COIN_INK, 0.2))


## The next level: a big gold ring with a soft halo, a white face with a star
## and the number, and a CURRENT tag over its shoulder. It bobs gently.
func _draw_current(c: Vector2, number: int, sink: float) -> void:
	var r := BIG / 2.0
	c.y += sin(_time * 2.2) * 5.0
	var pulse := 0.5 + 0.5 * sin(_time * 2.8)
	Smooth.circle(self, c, r + 22.0, Color(GOLD, 0.12 + 0.06 * pulse))
	Smooth.circle(self, c, r + 10.0, Color(GOLD, 0.3))
	Smooth.circle(self, c + Vector2(0, 10), r, GOLD_DARK)
	var top := c + Vector2(0, sink)
	Smooth.circle(self, top, r, GOLD)
	Smooth.ellipse(self, top + Vector2(0, -r * 0.55), Vector2(r * 0.6, r * 0.24), Color(1, 1, 1, 0.25))
	Smooth.circle(self, top, r * 0.66, Color("#E9B97A"))
	Smooth.circle(self, top, r * 0.62, Color.WHITE)
	var star := Smooth.star(top + Vector2(0, -r * 0.24), r * 0.17)
	star.append(star[0])
	Smooth.line(self, star, COIN_INK, 3.0)
	_number(top + Vector2(0, r * 0.18), number, 46, COIN_INK)
	# The CURRENT tag with a little pointer, over the node's top left.
	var font := Fonts.caps(800, 2)
	var text := "CURRENT"
	var fs := Fonts.TINY - 1
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var tag := Rect2(Vector2(c.x - r * 0.15 - tw / 2.0 - 20.0, c.y - r - 50.0), Vector2(tw + 40.0, 40.0))
	var tip := Vector2(tag.get_center().x, tag.end.y + 10.0)
	Smooth.rounded_rect(self, Rect2(tag.position + Vector2(0, 4), tag.size), 14.0, Color(0, 0, 0, 0.18))
	Smooth.polygon(self, PackedVector2Array([tip + Vector2(-10, -11), tip + Vector2(10, -11), tip]), TAG)
	Smooth.rounded_rect(self, tag, 14.0, TAG)
	draw_string(font, Vector2(tag.position.x + 20.0, tag.get_center().y + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


## The chapter's last level: a big cream medallion with a tower, its number,
## a lock badge while locked, and its name under it.
func _draw_summit(c: Vector2, i: int, sink: float) -> void:
	var r := SUMMIT / 2.0
	var locked: bool = _states[i] == LOCKED
	Smooth.circle(self, c, r + 12.0, Color(1, 0.9, 0.8, 0.2))
	Smooth.circle(self, c + Vector2(0, 9), r, Color("#D9AE94"))
	var top := c + Vector2(0, sink)
	Smooth.circle(self, top, r, Color("#F6DCCB"))
	Smooth.circle(self, top, r * 0.8, COIN)
	Glyph.draw(self, "tower", Rect2(top + Vector2(-r * 0.36, -r * 0.62), Vector2(r * 0.72, r * 0.72)), Color("#A0602E"))
	_number(top + Vector2(0, r * 0.42), _numbers[i], 34, COIN_INK)
	if locked:
		var badge := top + Vector2(0, -r - 4.0)
		Smooth.circle(self, badge + Vector2(0, 3), 26, Color(0, 0, 0, 0.15))
		Smooth.circle(self, badge, 26, Color("#FBE6D4"))
		Smooth.ring(self, badge, 25, 2.5, GOLD)
		Glyph.draw(self, "lock", Rect2(badge - Vector2(15, 16), Vector2(30, 30)), GOLD_DARK)
	elif _states[i] != CURRENT:
		_draw_stars_under(top + Vector2(0, r * 0.72), _stars[i])
	_label(c + Vector2(0, r + 44), summit_name, Fonts.TINY, label_color)


func _draw_stars_under(at: Vector2, stars: int) -> void:
	for k in 3:
		Smooth.polygon(self, Smooth.star(at + Vector2((k - 1) * 18.0, 0), 9.0), COIN_INK if k < stars else Color(COIN_INK, 0.2))


## A friend dozing beside the current node, on the side with more room, with
## a drifting "Zzz".
func _draw_companion(current: Vector2) -> void:
	var r := FRIEND / 2.0
	var x := size.x * (0.87 if current.x <= size.x * 0.5 else 0.13)
	var c := Vector2(x, current.y - 4.0)
	Smooth.circle(self, c + Vector2(0, 5), r, Color(0, 0, 0, 0.18))
	Smooth.circle(self, c, r, Color.WHITE)
	Smooth.ring(self, c, r - 2.0, 3.0, GOLD)
	var inner := Rect2(c - Vector2(r, r) * 0.72, Vector2(r, r) * 1.44)
	for layer in companion:
		if layer != null:
			draw_texture_rect(layer, inner, false)
	var font := Fonts.display(700)
	for k in 3:
		var at := c + Vector2(-r * 0.15 + k * 17.0, -r - 4.0 - k * 15.0 + sin(_time * 1.6 + k * 0.9) * 3.0)
		var fs := 32 - k * 6
		var alpha := (0.95 - k * 0.18) * (0.75 + 0.25 * sin(_time * 1.2 + k))
		draw_string(font, at + Vector2(0, 2), "Z" if k == 0 else "z", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(SHADOW, SHADOW.a * alpha))
		draw_string(font, at, "Z" if k == 0 else "z", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(label_color, alpha))
	if companion_name != "":
		_label(c + Vector2(0, r + 34), companion_name, Fonts.TINY - 2, label_color)


## Words under a node, with a soft shadow so they read on any part of the sky.
func _label(center: Vector2, text: String, font_size: int, color: Color) -> void:
	var font := Fonts.body(800)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var at := Vector2(center.x - w / 2.0, center.y)
	draw_string(font, at + Vector2(0, 2), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(SHADOW, SHADOW.a * color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _number(center: Vector2, number: int, font_size: int, color: Color) -> void:
	var font := Fonts.display(700)
	var text := str(number)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, center + Vector2(-w / 2.0, font_size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT:
		return
	var hit := _hit(event.position)
	if event.pressed:
		_press = hit
		queue_redraw()
		return
	var was := _press
	_press = -1
	queue_redraw()
	if hit >= 0 and hit == was:
		UiFeedback.tap()
		node_pressed.emit(hit)


## A swipe started on a node scrolls the map instead of opening the level.
func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN and _press >= 0:
		_press = -1
		queue_redraw()


func _hit(point: Vector2) -> int:
	for i in _numbers.size():
		if _states[i] == LOCKED:
			continue
		if point.distance_to(node_center(i)) <= _radius(i) + 10.0:
			return i
	return -1


## A screen reader hears the trail as one summary.
func _speak() -> void:
	var done := 0
	var current := -1
	for i in _states.size():
		if _states[i] == DONE or _states[i] == PERFECT:
			done += 1
		elif _states[i] == CURRENT:
			current = _numbers[i]
	accessibility_name = "Levels: %d done" % done + (", level %d next" % current if current > 0 else "")
