class_name RoundButton
extends Button
## A round icon button on a thin lip (undo, mark, hint lamp, restart, back).
## Optional count badge, and an `active` state with a glowing ring for toggles.

var tone: int
var icon_name: String
var caption := ""

var active := false:
	set(value):
		active = value
		queue_redraw()
var badge := 0:
	set(value):
		var grew := value > badge
		badge = maxi(0, value)
		queue_redraw()
		if grew and is_inside_tree():
			_bump()

var _press := 0.0
var _tween: Tween
var _diameter: float


## `spoken` is what a screen reader says; it defaults to the caption.
func _init(p_icon: String, p_tone := Tones.WOOD, diameter := 100.0, p_caption := "", spoken := "") -> void:
	icon_name = p_icon
	accessibility_name = spoken if spoken != "" else p_caption
	tone = p_tone
	caption = p_caption
	_diameter = diameter
	flat = true
	focus_mode = Control.FOCUS_ACCESSIBILITY  # reachable by screen readers, not by touch focus
	var caption_h := Fonts.SMALL * 1.4 if caption != "" else 0.0
	custom_minimum_size = Vector2(maxf(diameter, diameter * 1.15), diameter + caption_h)
	button_down.connect(func() -> void: _animate(1.0, 0.06, Tween.TRANS_QUAD))
	button_up.connect(func() -> void: _animate(0.0, 0.3, Tween.TRANS_BACK))
	pressed.connect(UiFeedback.tap)
	resized.connect(func() -> void: pivot_offset = size / 2.0)


func _draw() -> void:
	var lip := _diameter * 0.07
	var r := (_diameter - lip) / 2.0
	var center := Vector2(size.x / 2.0, r)
	var face := Tones.face(tone)
	var lip_color := Tones.lip(tone)
	if disabled:
		face = face.lerp(Palette.CARD_LINE, 0.6)
		lip_color = lip_color.lerp(Palette.CREAM_DARK, 0.6)
	if active:
		Smooth.circle(self, center + Vector2(0, lip / 2.0), r + 9.0, Color(Palette.GLOW, 0.55))
	Smooth.circle(self, center + Vector2(0, lip + 4), r, Color(0.3, 0.15, 0.05, 0.10))
	Smooth.circle(self, center + Vector2(0, lip), r, lip_color)
	var top := center + Vector2(0, lip * _press)
	Smooth.circle(self, top, r, face)
	Smooth.ellipse(self, top + Vector2(0, -r * 0.5), Vector2(r * 0.5, r * 0.18), Color(1, 1, 1, 0.12))
	var icon := r * 0.9
	Glyph.draw(self, icon_name, Rect2(top - Vector2(icon, icon) / 2.0, Vector2(icon, icon)), Tones.text(tone))
	if badge > 0:
		var at := center + Vector2(r * 0.72, -r * 0.72)
		Smooth.circle(self, at, r * 0.36, Color.WHITE)
		Smooth.circle(self, at, r * 0.3, Palette.BERRY)
		var font := Fonts.display(700)
		var text := str(badge) if badge < 100 else "99+"
		var fs := int(r * 0.38)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(font, at + Vector2(-w / 2.0, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
	if caption != "":
		var font := Fonts.body(700)
		var w := font.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, Fonts.SMALL).x
		draw_string(font, Vector2((size.x - w) / 2.0, _diameter + Fonts.SMALL * 1.05), caption, HORIZONTAL_ALIGNMENT_LEFT, -1, Fonts.SMALL, Palette.INK_SOFT)


func _animate(target: float, seconds: float, trans: int) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void:
		_press = v
		queue_redraw(), _press, target, seconds).set_trans(trans).set_ease(Tween.EASE_OUT)


func _bump() -> void:
	if not UiFeedback.reduced_motion():
		Motion.pop(self, 1.12)
