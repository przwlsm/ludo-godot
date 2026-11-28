class_name LevelPath
extends Control
## A winding trail of level nodes (Figma district maps), first level at the
## bottom. Each node is DONE, PERFECT (done with a leaf), CURRENT (big, glowing,
## gently bobbing) or LOCKED. Nodes come in as data; taps go out as
## `node_pressed(index)` for nodes that aren't locked.

signal node_pressed(index: int)

enum { DONE, PERFECT, CURRENT, LOCKED }

const NODE := 96.0
const BIG := 140.0
## Vertical room per node, so neighbours never overlap.
const STEP := 132.0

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
	custom_minimum_size = Vector2(0, nodes.size() * STEP + BIG * 0.6)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	set_process(not UiFeedback.reduced_motion() and _states.has(CURRENT))
	_speak()


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


## The index of the CURRENT node, or -1.
func current_index() -> int:
	return _states.find(CURRENT)


## Where node `i` sits: a winding trail from the bottom up, one STEP apart.
func node_center(i: int) -> Vector2:
	var y := size.y - BIG * 0.6 - i * STEP
	var x := size.x * 0.5 + sin(i * 0.95 + 0.3) * size.x * 0.3
	return Vector2(x, y)


func _draw() -> void:
	var count := _numbers.size()
	# Trail: dashes between nodes; solid gold up to the current node.
	for i in count - 1:
		var a := node_center(i)
		var b := node_center(i + 1)
		var walked: bool = _states[i + 1] != LOCKED
		var color := Color(Palette.HONEY, 0.95) if walked else Color(Palette.CARD, 0.55)
		var steps := int(a.distance_to(b) / 26.0)
		for step in steps:
			if step % 2 == 0 or walked:
				var from := a.lerp(b, float(step) / steps)
				var to := a.lerp(b, float(step + 1) / steps)
				Smooth.line(self, PackedVector2Array([from, to]), color, 10.0 if walked else 7.0)
	for i in count:
		_draw_node(i)


func _draw_node(i: int) -> void:
	var state: int = _states[i]
	var c := node_center(i)
	var pressed := 4.0 if _press == i else 0.0
	if state == CURRENT:
		var bob := sin(_time * 2.4) * 6.0
		c.y += bob
		var r := BIG / 2.0
		for ring in 4:
			Smooth.circle(self, c, r + 14.0 + ring * 9.0, Color(Palette.GLOW, 0.12 + 0.05 * sin(_time * 3.0)))
		Smooth.circle(self, c + Vector2(0, 8), r, Palette.HONEY_DARK)
		Smooth.circle(self, c + Vector2(0, pressed), r, Palette.HONEY)
		Smooth.circle(self, c + Vector2(0, pressed), r * 0.78, Palette.CARD)
		_number(c + Vector2(0, pressed), _numbers[i], 52, Palette.WOOD)
		return
	var r := NODE / 2.0
	var face := Palette.CARD if state != LOCKED else Color(Palette.CARD, 0.55)
	var lip := Palette.CREAM_DARK if state != LOCKED else Color(Palette.INK_FAINT, 0.4)
	Smooth.circle(self, c + Vector2(0, 7), r, lip)
	Smooth.circle(self, c + Vector2(0, pressed), r, face)
	if state == LOCKED:
		Glyph.draw(self, "lock", Rect2(c - Vector2(20, 20), Vector2(40, 40)), Color(Palette.INK_SOFT, 0.7))
		return
	_number(c + Vector2(0, pressed), _numbers[i], 38, Palette.INK)
	_draw_stars(c + Vector2(0, r - 2.0), _stars[i])
	if state == PERFECT:
		var leaf := c + Vector2(r * 0.72, -r * 0.72)
		Smooth.circle(self, leaf, 20, Palette.LEAF)
		Glyph.draw(self, "leaf", Rect2(leaf - Vector2(14, 14), Vector2(28, 28)), Color.WHITE)
	else:
		var tick := c + Vector2(r * 0.72, -r * 0.72)
		Smooth.circle(self, tick, 18, Palette.FOREST)
		Glyph.draw(self, "check", Rect2(tick - Vector2(12, 12), Vector2(24, 24)), Color.WHITE)


## Three small stars under a solved node, earned ones gold.
func _draw_stars(center: Vector2, earned: int) -> void:
	if earned <= 0:
		return
	for i in 3:
		var at := center + Vector2((i - 1) * 26.0, -4.0 if i == 1 else 0.0)
		var lit := i < earned
		Smooth.polygon(self, Smooth.star(at + Vector2(0, 2), 13.0), StarRow.GOLD_DARK if lit else Palette.CREAM_DARK)
		Smooth.polygon(self, Smooth.star(at, 13.0), StarRow.GOLD if lit else Palette.CARD)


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
		var r := (BIG if _states[i] == CURRENT else NODE) / 2.0 + 10.0
		if point.distance_to(node_center(i)) <= r:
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
