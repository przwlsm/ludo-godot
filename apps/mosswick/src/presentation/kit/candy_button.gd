class_name CandyButton
extends Button
## The soft pill button from the Figma screens: a flat face on a thin darker
## lip (the "4 px physical lip"), with a faint top light. It sinks onto the lip
## when pressed and springs back on release. `attract()` adds a slow breathing
## pulse and a shine sweep for the one main action on a screen. Text and icon
## are drawn here so they move with the face.

const LIP_RATIO := 0.08
const MAX_RADIUS := 999.0

var tone: int
var icon_name := ""
var label := ""
var font_size := Fonts.HEADING

var _press := 0.0
var _shine := -1.0
var _tween: Tween
var _attract: Tween


func _init(p_label: String, p_tone := Tones.LEAF, p_icon := "", height := 104.0) -> void:
	label = p_label
	tone = p_tone
	accessibility_name = p_label
	icon_name = p_icon
	flat = true
	focus_mode = Control.FOCUS_ACCESSIBILITY  # reachable by screen readers, not by touch focus
	custom_minimum_size = Vector2(height * 1.6, height)
	mouse_filter = Control.MOUSE_FILTER_STOP
	button_down.connect(_on_down)
	button_up.connect(_on_up)
	pressed.connect(UiFeedback.tap)
	resized.connect(func() -> void: pivot_offset = size / 2.0)


func set_label(text_value: String) -> void:
	label = text_value
	accessibility_name = text_value
	queue_redraw()


## Breathes and sweeps a shine every few seconds, to draw the eye.
func attract() -> void:
	if UiFeedback.reduced_motion() or _attract != null:
		return
	_attract = create_tween().set_loops()
	_attract.tween_interval(2.4)
	_attract.tween_method(_set_shine, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
	_attract.tween_callback(_set_shine.bind(-1.0))
	_attract.parallel().tween_property(self, "scale", Vector2(1.03, 1.03), 0.35).set_trans(Tween.TRANS_SINE)
	_attract.tween_property(self, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)


func _draw() -> void:
	var lip := size.y * LIP_RATIO
	var face_h := size.y - lip
	var radius := minf(face_h / 2.0, MAX_RADIUS)
	var drop := lip * _press
	var face := Tones.face(tone)
	var lip_color := Tones.lip(tone)
	if disabled and not Tones.ringed(tone):
		face = face.lerp(Palette.CARD_LINE, 0.65)
		lip_color = lip_color.lerp(Palette.CREAM_DARK, 0.65)
	# Soft contact shadow, then the lip, then the face with a faint top light.
	Smooth.rounded_rect(self, Rect2(Vector2(6, lip + 8), Vector2(size.x - 12, face_h)), radius, Color(0.3, 0.15, 0.05, 0.10))
	Smooth.rounded_rect(self, Rect2(Vector2(0, lip), Vector2(size.x, face_h)), radius, lip_color)
	var face_rect := Rect2(Vector2(0, drop), Vector2(size.x, face_h))
	if Tones.ringed(tone):
		Smooth.rounded_rect(self, face_rect, radius, face, maxf(3.0, face_h * 0.045), Palette.GOLD_TRIM)
	else:
		Smooth.rounded_rect(self, face_rect, radius, face)
	var shine := Rect2(face_rect.position + Vector2(radius * 0.6, face_h * 0.08), Vector2(size.x - radius * 1.2, face_h * 0.22))
	Smooth.rounded_rect(self, shine, shine.size.y / 2.0, Color(1, 1, 1, 0.13))
	if _shine >= 0.0:
		Shapes.draw_clipped(self, Shapes.sweep_band(face_rect, _shine), Shapes.rounded_rect(face_rect, radius), Color(1, 1, 1, 0.35))
	_draw_content(face_rect)


## The text size used when `wanted` is asked for: a long label shrinks a
## little rather than touching the button's round ends.
func fitted_size(wanted: int) -> int:
	var full := Fonts.display(700).get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, wanted).x + (wanted * 1.4 if icon_name != "" else 0.0)
	var room := size.x - size.y * (1.0 - LIP_RATIO) * 0.7
	return clampi(floori(wanted * room / maxf(1.0, full)), mini(16, wanted), wanted)


func _draw_content(face_rect: Rect2) -> void:
	var font := Fonts.display(700)
	var fs := fitted_size(font_size)
	var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
	var icon_size := fs * 1.05 if icon_name != "" else 0.0
	var gap := fs * 0.35 if icon_name != "" and label != "" else 0.0
	var total := icon_size + gap + text_size.x
	var x := face_rect.position.x + (face_rect.size.x - total) / 2.0
	var mid := face_rect.get_center().y
	var text_color := Tones.text(tone)
	if icon_name != "":
		Glyph.draw(self, icon_name, Rect2(Vector2(x, mid - icon_size / 2.0), Vector2(icon_size, icon_size)), text_color)
	if label == "":
		return
	var base := Vector2(x + icon_size + gap, mid + font.get_ascent(fs) * 0.36)
	var shadow := Tones.outline(tone)
	if shadow.a > 0.0:
		draw_string(font, base + Vector2(0, 2), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(shadow, 0.35))
	draw_string(font, base, label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, text_color)


func _on_down() -> void:
	_animate_press(1.0, 0.06, Tween.TRANS_QUAD)


func _on_up() -> void:
	_animate_press(0.0, 0.32, Tween.TRANS_BACK)


func _animate_press(target: float, seconds: float, trans: int) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_press, _press, target, seconds).set_trans(trans).set_ease(Tween.EASE_OUT)


func _set_press(value: float) -> void:
	_press = value
	queue_redraw()


func _set_shine(value: float) -> void:
	_shine = value
	queue_redraw()
