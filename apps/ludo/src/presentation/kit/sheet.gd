class_name Sheet
extends Control
## A bottom sheet over a dimmed screen: it slides up with a grab handle, holds
## any content, and slides away on a tap outside, the back button or close().
## Sheet.text_page() and Sheet.text_entry() build the two common kinds.

signal closed

var _panel: PanelContainer
var _column: VBoxContainer
var _dim: ColorRect


func _init(title_text := "", dark := false) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = Kit.OVERLAY_Z
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim = ColorRect.new()
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.color = Color(Palette.SCRIM, 0.0)
	_dim.gui_input.connect(func(event: InputEvent) -> void:
		var tap := event as InputEventMouseButton
		if tap != null and not tap.pressed:
			close()
	)
	add_child(_dim)
	_panel = PanelContainer.new()
	# Solid dark glass, so the page under it does not show through the text,
	# with the fine light edge along the top.
	var box := UiTheme.card(Color("#1d1f2e"), 34, 30, Color.TRANSPARENT)
	box.set_border_width_all(0)
	box.border_width_top = 2
	box.border_color = UiTheme.GLASS_EDGE
	box.corner_radius_bottom_left = 0
	box.corner_radius_bottom_right = 0
	box.content_margin_left = 28
	box.content_margin_right = 28
	box.content_margin_top = 16
	box.content_margin_bottom = 34
	_panel.add_theme_stylebox_override("panel", box)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_panel)
	_column = Kit.vbox(16)
	_panel.add_child(_column)
	var handle := Control.new()
	handle.custom_minimum_size = Vector2(0, 10)
	handle.draw.connect(func() -> void:
		Smooth.rounded_rect(handle, Rect2(Vector2(handle.size.x / 2.0 - 30, 0), Vector2(60, 7)), 4, Palette.TRACK)
	)
	_column.add_child(handle)
	if title_text != "":
		_column.add_child(Kit.title(title_text, 34, Palette.EMERALD_TEXT if dark else Palette.TEXT))


func add(control: Control) -> void:
	_column.add_child(control)


func _ready() -> void:
	await get_tree().process_frame
	var height := _panel.size.y
	_panel.position.y = size.y
	var tween := create_tween().set_parallel()
	tween.tween_property(_dim, "color:a", Palette.SCRIM.a, 0.25)
	tween.tween_property(_panel, "position:y", size.y - height, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(_dim, "color:a", 0.0, 0.2)
	tween.tween_property(_panel, "position:y", size.y, 0.24).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(func() -> void:
		closed.emit()
		queue_free()
	)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


## A sheet of paragraphs: [heading, text] pairs, with a Got it button.
static func text_page(host: Control, title_text: String, sections: Array) -> Sheet:
	var sheet := Sheet.new(title_text)
	for section: Array in sections:
		if section[0] != "":
			sheet.add(UiTheme.label(section[0], UiTheme.BODY - 2, Palette.TEXT, 700))
		sheet.add(Kit.body(section[1], 22, Palette.MUTED, true))
	var ok := CtaButton.new("Got it", "secondary", false, 84)
	ok.pressed.connect(sheet.close)
	sheet.add(ok)
	host.add_child(sheet)
	return sheet


## A sheet with a hint, one text field and a button; `on_done` gets the text
## as typed (the caller tidies it).
static func text_entry(host: Control, title_text: String, hint: String, button_text: String, on_done: Callable, text := "", placeholder := "", max_length := 0) -> Sheet:
	var sheet := Sheet.new(title_text)
	sheet.add(Kit.body(hint, 22, Palette.SUBTLE, true))
	var field := LineEdit.new()
	field.text = text
	field.placeholder_text = placeholder
	field.max_length = max_length
	field.custom_minimum_size = Vector2(0, 88)
	field.add_theme_font_size_override("font_size", UiTheme.BODY)
	field.add_theme_color_override("font_color", Palette.TEXT)
	field.add_theme_color_override("font_placeholder_color", Palette.SUBTLE)
	field.add_theme_color_override("caret_color", Palette.BRAND)
	var box := UiTheme.card(Palette.SURFACE_LOW, 22, 0, Palette.BORDER)
	box.content_margin_left = 24
	box.content_margin_right = 24
	field.add_theme_stylebox_override("normal", box)
	field.add_theme_stylebox_override("focus", box)
	sheet.add(field)
	var done := CtaButton.new(button_text, "primary", true, 92)
	var submit := func(_text := "") -> void:
		on_done.call(field.text)
		sheet.close()
	done.pressed.connect(submit)
	field.text_submitted.connect(submit)
	sheet.add(done)
	host.add_child(sheet)
	field.grab_focus.call_deferred()
	return sheet
