class_name CardButton
extends PanelContainer
## A rounded card that works as a button: a flat surface on a soft dark
## shadow, as in the design. Plain cards take the surface colour; coloured
## cards give their own two colours for a top-to-bottom gradient. glow() adds
## the design's soft colour blooms, kept inside the rounded corners. It sinks
## slightly under the finger. Put any content inside with add_child().

signal pressed

## A finger that moves this far is scrolling, not tapping.
const DRAG_CANCEL := 18.0
const LIP := UiTheme.HARD_LIP

var enabled := true
var _down := false
var _press_at := Vector2.ZERO
var _material: ShaderMaterial
var _colors: Array
var _edge := UiTheme.INK_EDGE
var _face: ColorRect
var _glows := 0


## `fill` is the card colour; give `fill_bottom` for a top-to-bottom gradient.
## `lip` is a darker edge under the card (none by default).
func _init(fill := Palette.SURFACE, padding := 24, fill_bottom := Color.TRANSPARENT, radius := UiTheme.RADIUS, lip := LIP) -> void:
	# Pass, so a drag that starts on the card still scrolls the page.
	mouse_filter = Control.MOUSE_FILTER_PASS
	lip = maxf(lip, UiTheme.HARD_LIP)
	if fill == Palette.SURFACE and fill_bottom.a <= 0.0:
		_colors = UiTheme.face_colors("card")
	else:
		var bottom := fill_bottom if fill_bottom.a > 0.0 else fill.darkened(0.08)
		_colors = [fill, bottom, Color.TRANSPARENT, bottom.darkened(0.35), Color(1, 1, 1, 0.05), 0.0]
	# The style box sets the padding and casts the shadow; the face is the shader.
	var box := UiTheme.card(fill, radius, 10, Color.TRANSPARENT)
	box.draw_center = false
	box.set_border_width_all(0)
	box.set_content_margin_all(padding)
	box.content_margin_bottom = padding + lip
	add_theme_stylebox_override("panel", box)
	var face := ColorRect.new()
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = UiTheme.face_material(_colors, radius, lip, _edge)
	face.material = _material
	face.resized.connect(func() -> void: _material.set_shader_parameter("rect_size", face.size))
	add_child(face)
	_face = face
	# The face covers the whole card, padding included.
	sort_children.connect(func() -> void: fit_child_in_rect(face, Rect2(Vector2.ZERO, size)))
	resized.connect(func() -> void: pivot_offset = size / 2.0)


## A soft bloom of `color` (the design's blurred circles), drawn by the face
## so it stays inside the rounded corners: centred at `anchor` (a fraction of
## the card, e.g. (1, 0) for the top right corner) moved by `offset` pixels,
## fading out over `radius`. A card holds two.
func glow(anchor: Vector2, offset: Vector2, radius: float, color: Color) -> void:
	_glows += 1
	assert(_glows <= 2, "A card holds two glows")
	var slot := "glow%d_" % _glows
	_material.set_shader_parameter(slot + "color", color)
	_material.set_shader_parameter(slot + "anchor", anchor)
	_material.set_shader_parameter(slot + "offset", offset)
	_material.set_shader_parameter(slot + "radius", radius)


## Outlines the card in `color` (an "in use" or "ready" mark), or restores the
## normal edge with Color.TRANSPARENT.
func highlight(color: Color, width := 3.0) -> void:
	var on := color.a > 0.0
	_material.set_shader_parameter("edge_color", color if on else _colors[2])
	_material.set_shader_parameter("edge_width", width if on else _edge)


func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and _down and motion.position.distance_to(_press_at) > DRAG_CANCEL:
		_release()
		return
	var tap := event as InputEventMouseButton
	if not enabled or tap == null or tap.button_index != MOUSE_BUTTON_LEFT:
		return
	if tap.pressed:
		_down = true
		_press_at = tap.position
		create_tween().tween_property(self, "scale", Vector2(0.98, 0.98), 0.07)
	elif _down:
		_release()
		if Rect2(Vector2.ZERO, size).has_point(tap.position):
			UiFeedback.tap()
			pressed.emit()


func _release() -> void:
	_down = false
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _down:
		_release()
