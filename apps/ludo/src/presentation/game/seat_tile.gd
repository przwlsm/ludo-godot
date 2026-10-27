class_name SeatTile
extends Control
## One player across the top of the table: a rounded avatar with their
## initials in a white frame and an online dot, their name in the seat's
## colour and a dot per coin home (or their score). The seat on turn stands
## on a tall panel of its colour that breathes; a chat bubble can pop above.

var color: String
var _tint: Color
var _name: String
var _home := 0
var _goal := 4
var _score := -1
var _active := 0.0
var _time := 0.0
var _bubble := ""
var _bubble_life := 0.0


func _init(p_color: String, tint: Color, display_name: String) -> void:
	color = p_color
	_tint = tint
	_name = display_name
	custom_minimum_size = Vector2(150, 170)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_progress(home: int, goal: int, score := -1) -> void:
	if home > _home and is_inside_tree():
		Motion.pop(self, 1.08)
	_home = home
	_goal = goal
	_score = score
	queue_redraw()


func set_active(on: bool) -> void:
	create_tween().tween_method(func(v: float) -> void:
		_active = v
		queue_redraw()
	, _active, 1.0 if on else 0.0, 0.25)


## A short chat line floating above the tile for a few seconds.
func say(text: String) -> void:
	_bubble = text
	_bubble_life = 2.6
	pivot_offset = size / 2.0


func _process(delta: float) -> void:
	_time += delta
	if _bubble_life > 0.0:
		_bubble_life -= delta
		queue_redraw()
	elif _active > 0.0:
		queue_redraw()


func _draw() -> void:
	var c := Vector2(size.x / 2.0, 52)
	if _active > 0.01:
		var breathe := 0.04 * sin(_time * 3.0)
		var panel := Rect2(Vector2(c.x - 46, 4), Vector2(92, size.y - 8))
		Smooth.rounded_rect(self, panel, 22, Color(_tint, (0.75 + breathe) * _active))
		Textures.draw_at(self, Textures.soft(), panel.get_center(), panel.size * 0.9, Color(_tint, 0.25 * _active))
	var tile := Rect2(c - Vector2(34, 34), Vector2(68, 68))
	Smooth.rounded_rect(self, tile, 20, Color.WHITE)
	Smooth.rounded_rect(self, tile.grow(-4), 17, Palette.avatar_color(_name))
	ScreenKit.centered_text(self, Kit.initials(_name), c, 21, Color.WHITE, UiTheme.font(800))
	Smooth.circle(self, tile.end - Vector2(4, 4), 9, Color(0.08, 0.16, 0.11))
	Smooth.circle(self, tile.end - Vector2(4, 4), 6, Palette.GREEN_FILL)
	var name_color := Color.WHITE if _active > 0.5 else _tint.lightened(0.35)
	ScreenKit.centered_text(self, _name, Vector2(c.x, 112), 19, name_color, UiTheme.font(700))
	if _score >= 0:
		ScreenKit.centered_text(self, "%d pts" % _score, Vector2(c.x, 140), 16, Color(1, 1, 1, 0.75), UiTheme.font(700))
	else:
		var gap := 13.0
		var start := c.x - gap * (_goal - 1) / 2.0
		for i in _goal:
			var at := Vector2(start + i * gap, 140)
			if i < _home:
				Smooth.circle(self, at, 4.5, Color.WHITE if _active > 0.5 else _tint.lightened(0.2))
			else:
				Smooth.circle(self, at, 3.0, Color(1, 1, 1, 0.35))
	if _bubble_life > 0.0:
		var fade := clampf(_bubble_life / 0.4, 0.0, 1.0) * clampf((2.6 - _bubble_life) / 0.15, 0.0, 1.0)
		var font := UiTheme.font(800)
		var width := font.get_string_size(_bubble, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 28.0
		var bubble := Rect2(Vector2(c.x - width / 2.0, -38 - 8 * (1.0 - fade)), Vector2(width, 38))
		Smooth.rounded_rect(self, bubble, 19, Color(1, 1, 1, 0.95 * fade))
		Smooth.polygon(self, PackedVector2Array([Vector2(c.x - 7, bubble.end.y - 1), Vector2(c.x + 7, bubble.end.y - 1), Vector2(c.x, bubble.end.y + 8)]), Color(1, 1, 1, 0.95 * fade))
		ScreenKit.centered_text(self, _bubble, bubble.get_center(), 18, Color(0.12, 0.16, 0.13, fade), font)
