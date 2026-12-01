class_name CounterPill
extends Button
## A HUD capsule from the Figma headers: a white pill with an icon, a bold
## number and an optional green "+" knob.
## Changes count up or down smoothly; a gain pops and sparkles.

var icon_name: String
var icon_color: Color
var show_plus: bool
## What a screen reader says, with %d for the number ("Hint lamps: %d").
var spoken := "%d"
## The night look: dark glass in a gold edge, cream number.
var night := false:
	set(value):
		night = value
		queue_redraw()

var _value := 0
var _shown := 0.0
var _tween: Tween


func _init(p_icon: String, p_icon_color: Color, value := 0, p_show_plus := true) -> void:
	icon_name = p_icon
	icon_color = p_icon_color
	show_plus = p_show_plus
	_value = value
	_shown = value
	flat = true
	focus_mode = Control.FOCUS_ACCESSIBILITY  # reachable by screen readers, not by touch focus
	custom_minimum_size = Vector2(196 if show_plus else 150, 72)
	pressed.connect(UiFeedback.tap)
	resized.connect(func() -> void: pivot_offset = size / 2.0)
	ready.connect(_fit)


func set_value(value: int) -> void:
	if value == _value:
		return
	var gained := value > _value
	_value = value
	accessibility_name = spoken % value
	_fit()
	if _tween != null:
		_tween.kill()
	if UiFeedback.reduced_motion():
		_shown = value
		queue_redraw()
		return
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void:
		if roundi(v) != roundi(_shown):
			UiFeedback.haptic("count")  # a ratchet you feel as the number rolls
		_shown = v
		queue_redraw(), _shown, float(value), 0.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if gained and is_inside_tree():
		Motion.pop(self, 1.12)
		Sparkle.burst(self, Vector2(size.y / 2.0, size.y / 2.0), Palette.GLOW, 14, 26.0)


func _draw() -> void:
	var h := size.y
	Smooth.rounded_rect(self, Rect2(Vector2(0, 5), size), h / 2.0, Color(0.45, 0.22, 0.1, 0.08) if not night else Color(0, 0, 0, 0.3))
	if night:
		Smooth.rounded_rect(self, Rect2(Vector2.ZERO, size), h / 2.0, Palette.GLASS, 3.0, Palette.GOLD_TRIM)
	else:
		Smooth.rounded_rect(self, Rect2(Vector2.ZERO, size), h / 2.0, Palette.CARD, 2.0, Palette.CARD_LINE)
	var icon := h * 0.46
	Glyph.draw(self, icon_name, Rect2(Vector2(h * 0.3, (h - icon) / 2.0), Vector2(icon, icon)), icon_color)
	var font := Fonts.body(800)
	var fs := int(h * 0.38)
	draw_string(font, Vector2(h * 0.3 + icon + h * 0.14, h / 2.0 + fs * 0.36), _format(roundi(_shown)), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Palette.NIGHT_INK if night else Palette.INK)
	if show_plus:
		var c := Vector2(size.x - h / 2.0, h / 2.0)
		Smooth.circle(self, c + Vector2(0, 3), h * 0.3, Palette.FOREST_DARK)
		Smooth.circle(self, c, h * 0.3, Palette.FOREST)
		Glyph.draw(self, "plus", Rect2(c - Vector2(h, h) * 0.2, Vector2(h, h) * 0.4), Color.WHITE)


## Widens to fit the icon, the number and the "+" knob, so a big number never
## slides under the knob. (A Button ignores a script's _get_minimum_size, so
## this sets custom_minimum_size; a screen's wider setting is kept.)
func _fit() -> void:
	custom_minimum_size.x = maxf(custom_minimum_size.x, _needed_width())


func _needed_width() -> float:
	var h := maxf(custom_minimum_size.y, 1.0)
	var fs := int(h * 0.38)
	var text := Fonts.body(800).get_string_size(_format(maxi(_value, roundi(_shown))), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var width := h * 0.3 + h * 0.46 + h * 0.14 + text + h * 0.32
	if show_plus:
		width += h * 0.66
	return ceilf(width)


func _format(n: int) -> String:
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if n < 0 else "") + digits + out
