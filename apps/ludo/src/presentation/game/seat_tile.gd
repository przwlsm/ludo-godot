class_name SeatTile
extends Control
## One player's pod beside the board, as in the design: a rounded portrait
## with a badge ("YOU", "P2", "AI") and a glowing dot in the seat's colour,
## the name, and a dot per pawn home (or the score). The pod on turn glows in
## its colour and wears a gold "YOUR TURN" (or "TURN") crown tag; a chat bubble
## can pop above it. `right` mirrors the pod for the right-hand side.

var color: String
var _tint: Color
var _name: String
var _badge: String
var _you: bool
var _right: bool
var _portrait: Texture2D
var _home := 0
var _goal := 4
var _score := -1
var _active := 0.0
var _time := 0.0
var _bubble := ""
var _bubble_life := 0.0


func _init(p_color: String, tint: Color, display_name: String, badge := "", you := false, right := false) -> void:
	color = p_color
	_tint = tint
	_name = display_name
	_badge = badge
	_you = you
	_right = right
	_portrait = Art.portrait(p_color, you)
	custom_minimum_size = Vector2(0, 112)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_progress(home: int, goal: int, score := -1) -> void:
	if home > _home and is_inside_tree():
		Motion.pop(self, 1.05)
	_home = home
	_goal = goal
	_score = score
	queue_redraw()


func set_active(on: bool) -> void:
	create_tween().tween_method(func(v: float) -> void:
		_active = v
		queue_redraw()
	, _active, 1.0 if on else 0.0, 0.25)


## A short chat line floating above the pod for a few seconds.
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
	var pod := Rect2(Vector2(0, 14), Vector2(size.x, size.y - 14))
	# The pod: a dark rounded card; on turn it glows in the seat's colour.
	if _active > 0.01:
		var breathe := 0.5 + 0.5 * sin(_time * 3.0)
		Smooth.glow(self, pod, 30, Color(_tint, (0.35 + 0.15 * breathe) * _active), 18)
		Smooth.rounded_rect(self, pod, 30, Palette.HIGH.lerp(Palette.LOW, 0.3))
		Smooth.rounded_rect(self, pod, 30, Color(_tint, 0.18 * _active))
	else:
		Smooth.rounded_rect(self, pod, 30, Color(Palette.LOW, 0.95))
	var side := 81.0
	var tile := Rect2(Vector2(pod.end.x - side - 11 if _right else pod.position.x + 11, pod.position.y + (pod.size.y - side) / 2.0), Vector2(side, side))
	Smooth.rounded_rect(self, tile, 22, Palette.BRIGHT)
	if _portrait != null:
		draw_texture_rect(_portrait, tile.grow(-2), false)
	if _you and _active > 0.5:
		Smooth.rounded_rect(self, tile, 22, Color.TRANSPARENT, 3.0, Palette.TERTIARY)
	# The badge on the outer corner, the colour dot on the inner one.
	if _badge != "":
		var font := UiTheme.display_font(800)
		var w := font.get_string_size(_badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 16
		var at := Vector2(tile.end.x - w + 10 if _right else tile.position.x - 10, tile.position.y - 10)
		var badge_fill := Palette.TERTIARY_C if _you else _tint
		Smooth.rounded_rect(self, Rect2(at, Vector2(w, 26)), 13, badge_fill)
		ScreenKit.centered_text(self, _badge, at + Vector2(w / 2.0, 13), 16, Color.WHITE if badge_fill.get_luminance() < 0.6 else Palette.INK, font)
	var dot := Vector2(tile.position.x + 4 if _right else tile.end.x - 4, tile.end.y - 4)
	Smooth.circle(self, dot, 14, Palette.LOWEST)
	Textures.draw_at(self, Textures.soft(), dot, 18.0, Color(_tint, 0.8))
	Smooth.circle(self, dot, 9, _tint)
	# Name, then pawns home (or score).
	var font_name := UiTheme.display_font(700)
	var text_x := tile.position.x - 15 if _right else tile.end.x + 15
	var room := (tile.position.x - pod.position.x - 26) if _right else (pod.end.x - tile.end.x - 26)
	var title := _name
	while title.length() > 3 and font_name.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x > room:
		title = title.left(title.length() - 2) + "…"
	var name_w := font_name.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_string(font_name, Vector2(text_x - name_w if _right else text_x, pod.position.y + pod.size.y / 2.0 - 8), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Palette.ON_SURFACE)
	var line_y := pod.position.y + pod.size.y / 2.0 + 24
	if _score >= 0:
		var points := "%d pts" % _score
		var pw := UiTheme.font(600).get_string_size(points, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		draw_string(UiTheme.font(600), Vector2(text_x - pw if _right else text_x, line_y + 6), points, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Palette.SECONDARY_C)
	else:
		var gap := 17.0
		for i in _goal:
			var x := (text_x - 7 - i * gap) if _right else (text_x + 7 + i * gap)
			if i < _home:
				Smooth.circle(self, Vector2(x, line_y), 6, _tint)
			else:
				Smooth.ring(self, Vector2(x, line_y), 5, 2, Color(Palette.ON_VARIANT, 0.4))
	# The crown tag on turn.
	if _active > 0.5:
		var label := "YOUR TURN" if _you else "TURN"
		var font := UiTheme.caps_font()
		var w := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 52
		var at := Vector2(pod.get_center().x - w / 2.0, pod.position.y - 14)
		Smooth.rounded_rect(self, Rect2(at, Vector2(w, 28)), 14, Palette.SECONDARY_C)
		Symbol.paint(self, "crown", at + Vector2(19, 14), 20, Palette.ON_SECONDARY_C, true)
		draw_string(font, at + Vector2(34, 20), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Palette.ON_SECONDARY_C)
	if _bubble_life > 0.0:
		var fade := clampf(_bubble_life / 0.4, 0.0, 1.0) * clampf((2.6 - _bubble_life) / 0.15, 0.0, 1.0)
		var font := UiTheme.display_font(700)
		var width := font.get_string_size(_bubble, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 28.0
		var c := tile.get_center().x
		var bubble := Rect2(Vector2(clampf(c - width / 2.0, 0, size.x - width), -40 - 8 * (1.0 - fade)), Vector2(width, 38))
		Smooth.rounded_rect(self, bubble, 19, Color(Palette.BRIGHT, 0.97 * fade))
		ScreenKit.centered_text(self, _bubble, bubble.get_center(), 18, Color(Palette.SECONDARY, fade), font)
