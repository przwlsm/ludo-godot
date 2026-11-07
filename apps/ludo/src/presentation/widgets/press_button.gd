class_name PressButton
extends Button
## A glossy enamel (or glass) game button standing on a shallow lip of its
## own colour: under the finger the face sinks onto the lip and the button squashes,
## then springs back, with a soft click and a light tap of vibration. Optional
## icon beside the text.

## A finger that moves this far is scrolling, not tapping.
const DRAG_CANCEL := 18.0

var kind := "outline"
## Corner radius of the face; half the height makes a round button.
var radius := float(UiTheme.RADIUS)
## Width of the fine line around the face.
var edge := UiTheme.INK_EDGE
var _press_at := Vector2.ZERO
var _content: HBoxContainer
var _face: ColorRect
var _material: ShaderMaterial
var _label: Label
var _icon: Icon
var _symbol: Symbol


## `p_kind` is a UiTheme.buttons() rank: primary (amber), play (red, starts
## a match), secondary and outline (glass), light (white), success, danger,
## quiet or icon.
func _init(p_text := "", p_kind := "outline", icon_kind := "", height := 88.0, font_size := UiTheme.BODY) -> void:
	kind = p_kind
	custom_minimum_size = Vector2(0, height)
	focus_mode = Control.FOCUS_NONE
	# Pass, so a drag that starts on the button still scrolls the page.
	mouse_filter = Control.MOUSE_FILTER_PASS

	_face = ColorRect.new()
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = UiTheme.face_material(UiTheme.face_colors(kind), float(UiTheme.RADIUS), _lip(), edge)
	_face.material = _material
	_face.resized.connect(func() -> void: _material.set_shader_parameter("rect_size", _face.size))
	add_child(_face)

	_content = HBoxContainer.new()
	_content.alignment = BoxContainer.ALIGNMENT_CENTER
	_content.add_theme_constant_override("separation", 12)
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# The content centres on the face, above the shadow.
	_content.offset_bottom = -_lip()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_content)
	if SymbolCodes.CODES.has(icon_kind):
		_symbol = Symbol.new(icon_kind, font_size * 1.2, UiTheme.text_color(kind), true)
		_content.add_child(_symbol)
	elif icon_kind != "":
		_icon = Icon.new(icon_kind, font_size * 1.15, UiTheme.text_color(kind))
		_content.add_child(_icon)
	_label = UiTheme.label(p_text, font_size, UiTheme.text_color(kind), 700)
	_label.add_theme_font_override("font", UiTheme.display_font())
	_label.visible = p_text != ""
	_content.add_child(_label)
	_paint()

	button_down.connect(_on_down)
	button_up.connect(_on_up)
	pressed.connect(func() -> void: UiFeedback.tap())
	resized.connect(func() -> void: pivot_offset = size / 2.0)


## Adds something after the label, e.g. a second icon.
func append(control: Control) -> void:
	_content.add_child(control)


func set_label(value: String) -> void:
	_label.text = value
	_label.visible = value != ""


func set_kind(value: String) -> void:
	kind = value
	_paint()


func _paint() -> void:
	var ink := Palette.SUBTLE if disabled else UiTheme.text_color(kind)
	_label.add_theme_color_override("font_color", ink)
	if _icon != null:
		_icon.color = ink
	if _symbol != null:
		_symbol.set_color(ink)
	_content.offset_bottom = -_lip()
	# Disabled is a flat neutral slab, never a faded colour.
	UiTheme.paint_face(_material, UiTheme.face_colors("quiet" if disabled else kind), radius, _lip(), edge)
	# The face is drawn by the shader; the style boxes only cast the shadow
	# and set the padding.
	for state in ["normal", "hover", "pressed", "disabled"]:
		var box := UiTheme.button_box("quiet" if disabled else kind, state == "pressed", int(radius))
		box.draw_center = false
		box.set_border_width_all(0)
		add_theme_stylebox_override(state, box)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())


func _gui_input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if tap != null and tap.pressed:
		_press_at = tap.position
	var motion := event as InputEventMouseMotion
	if motion != null and button_pressed and motion.position.distance_to(_press_at) > DRAG_CANCEL:
		# The page is scrolling: drop the press so letting go does not fire it.
		disabled = true
		disabled = false
		_on_up()


func _on_down() -> void:
	if _lip() > 0.0:
		_content.position.y = _lip() - UiTheme.PRESSED_LIP
		_material.set_shader_parameter("lip", UiTheme.PRESSED_LIP)
	create_tween().tween_property(self, "scale", Vector2(0.95, 0.93), 0.06)


func _on_up() -> void:
	_content.position.y = 0
	_material.set_shader_parameter("lip", _lip())
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## The shelf under this rank: the 3D buttons have one, flat ones do not.
func _lip() -> float:
	var shelf: Color = UiTheme.face_colors("quiet" if disabled else kind)[3]
	return UiTheme.BUTTON_LIP if shelf.a > 0.0 else 0.0


## Enables or disables the button; disabled shows as a flat neutral slab.
func set_enabled(on: bool) -> void:
	disabled = not on
	_paint()
