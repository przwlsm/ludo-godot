class_name ScreenKit
## Shared pieces every screen builds with, so all screens follow one layout:
## the page frame, a scroller, a header with a back button, section titles,
## icon tiles, tags and toasts. (The hub frame with the app header and the tab
## bar is HubFrame, in components/.)

const GRADIENT := preload("res://src/presentation/shaders/gradient_card.gdshader")
const RAYS := preload("res://src/presentation/shaders/rays.gdshader")

## A padded full-screen column to build the page in.
static func page(screen: Control, side := 24, top := 16, bottom := 16) -> VBoxContainer:
	var margin := Kit.pad(null, side, top, side, bottom)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(margin)
	var column := Kit.vbox(16)
	margin.add_child(column)
	return column


## A vertical scroller that fills the rest of `parent`; returns its content column.
static func scroller(parent: Control, separation := 16) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	parent.add_child(scroll)
	pass_drags(scroll)
	# Room for card shadows at the edges.
	var column := Kit.vbox(separation)
	var margin := Kit.pad(column, 4, 4, 4, 4)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)
	return column


## A hidden-bar scroller filling all of `parent` with page margins around its
## content; returns the content column (`gap` between its children).
static func page_scroller(parent: Control, gap := 30, side := 30, top := 30, bottom := 44) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	parent.add_child(scroll)
	pass_drags(scroll)
	var column := Kit.vbox(gap)
	var margin := Kit.pad(column, side, top, side, bottom)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(margin)
	return column


## Lets a drag that starts anywhere on the page scroll it. Godot's panels,
## colour rects and plain drawn controls stop touches by default, so a swipe
## that begins on a decorative card never reaches the scroller. Anything
## added under `scroll` that stops touches but has no tap handling of its own
## (no script, nothing listening to gui_input) is switched to pass them on.
## Buttons, cards and tappable links are left as they are.
static func pass_drags(scroll: ScrollContainer) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	var on_added := func(node: Node) -> void:
		var control := node as Control
		if control == null or control.mouse_filter != Control.MOUSE_FILTER_STOP or control.get_script() != null:
			return
		if not control.gui_input.get_connections().is_empty() or control is BaseButton or control is LineEdit or control is ScrollContainer:
			return
		if is_instance_valid(scroll) and scroll.is_ancestor_of(control):
			control.mouse_filter = Control.MOUSE_FILTER_PASS
	tree.node_added.connect(on_added)
	scroll.tree_exiting.connect(func() -> void:
		if tree.node_added.is_connected(on_added):
			tree.node_added.disconnect(on_added)
	, CONNECT_ONE_SHOT)


## Back button and a centred title, for screens that are not tabs.
static func header(title: String, on_back: Callable, right: Array = []) -> HBoxContainer:
	var row := Kit.hbox(12)
	var back := icon_button("back", 64)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(on_back)
	row.add_child(back)
	var label := UiTheme.page_label(title, UiTheme.TITLE, 800)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	# A long title shortens with an ellipsis rather than widening the screen.
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.custom_minimum_size.x = 80
	row.add_child(label)
	for control in right:
		control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(control)
	if right.is_empty():
		# Balances the back button so the title sits in the middle of the screen.
		var spacer := Control.new()
		spacer.custom_minimum_size = Vector2(64, 0)
		row.add_child(spacer)
	return row


## A screen title for a tab (no back button).
static func title(text: String) -> Label:
	return UiTheme.page_label(text, UiTheme.HEADLINE, 800)


## A round grey button with an icon.
static func icon_button(kind: String, side := 72.0) -> PressButton:
	var button := PressButton.new("", "icon", kind, side, 28)
	button.custom_minimum_size = Vector2(side, side)
	button.radius = side / 2.0
	button.set_kind("icon")
	return button


static func section(text: String) -> Label:
	var label := UiTheme.page_label(text.to_upper(), UiTheme.CAPTION - 2, 700, Palette.ON_PAGE_MUTED)
	label.add_theme_font_override("font", UiTheme.caps_font())
	return label


## A soft rounded square in a colour with a white icon on it.
static func icon_tile(kind: String, fill: Color, side := 72.0) -> Control:
	var tile := Control.new()
	tile.custom_minimum_size = Vector2(side, side)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.draw.connect(func() -> void:
		Smooth.rounded_rect(tile, Rect2(Vector2.ZERO, tile.size), side * 0.3, fill)
		Icon.paint(tile, kind, Rect2(tile.size * 0.22, tile.size * 0.56), Palette.ON_NAVY if fill.get_luminance() < 0.6 else Palette.TEXT)
	)
	return tile


## A preview image cut to a rounded rectangle.
static func rounded_image(texture: Texture2D, radius := 22.0, zoom := 1.0) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = preload("res://src/presentation/shaders/rounded_image.gdshader")
	material.set_shader_parameter("image", texture)
	material.set_shader_parameter("radius", radius)
	material.set_shader_parameter("zoom", zoom)
	if texture != null:
		material.set_shader_parameter("image_aspect", texture.get_width() / float(texture.get_height()))
	rect.material = material
	rect.resized.connect(func() -> void: material.set_shader_parameter("rect_size", rect.size))
	return rect


## A rounded rectangle filled with a gentle top-to-bottom gradient, for the
## one navy hero card on a screen.
static func gradient_rect(a: Color, b: Color, radius := 24.0, gloss := 0.0) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = GRADIENT
	material.set_shader_parameter("color_a", a)
	material.set_shader_parameter("color_b", b)
	material.set_shader_parameter("radius", radius)
	material.set_shader_parameter("gloss", gloss)
	# A full-screen background has no top edge to catch the light.
	material.set_shader_parameter("rim", 0.22 if radius > 0.0 else 0.0)
	rect.material = material
	rect.resized.connect(func() -> void: material.set_shader_parameter("rect_size", rect.size))
	return rect


## Soft rays, kept for the one celebration moment: winning.
static func rays(color := Palette.GOLD_LIGHT, strength := 0.3, center := Vector2(0.5, 0.5)) -> ColorRect:
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = RAYS
	material.set_shader_parameter("ray_color", color)
	material.set_shader_parameter("strength", strength)
	material.set_shader_parameter("center", center)
	rect.material = material
	rect.resized.connect(func() -> void: material.set_shader_parameter("aspect", rect.size.x / maxf(1.0, rect.size.y)))
	return rect


## A small rounded tag, e.g. "3 READY" or "EQUIPPED".
static func tag(text: String, fill: Color, ink: Color, size := 19) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := UiTheme.card(fill, UiTheme.PILL, 0, Color.TRANSPARENT, 0)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 3
	box.content_margin_bottom = 3
	panel.add_theme_stylebox_override("panel", box)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var label := UiTheme.label(text, size, ink, 700)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(label)
	return panel


## A navy toast that drops in from the top of `screen`, then fades.
static func toast(screen: Control, text: String, icon_kind := "check") -> void:
	var panel := PanelContainer.new()
	var box := UiTheme.card(Palette.SURFACE_HIGH, UiTheme.PILL, 16, Color.TRANSPARENT, 0)
	box.content_margin_left = 20
	box.content_margin_right = 28
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", box)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := Kit.hbox(12)
	row.add_child(Icon.new(icon_kind, 34, Palette.GOLD if icon_kind != "check" else Palette.GREEN_FILL))
	row.add_child(UiTheme.label(text, UiTheme.LABEL, Palette.ON_NAVY, 600))
	panel.add_child(row)
	panel.z_index = Kit.OVERLAY_Z
	screen.add_child(panel)
	panel.position = Vector2((screen.size.x - panel.get_combined_minimum_size().x) / 2.0, -120)
	var tween := panel.create_tween()
	tween.tween_property(panel, "position:y", 24.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_interval(1.6)
	tween.tween_property(panel, "modulate:a", 0.0, 0.3)
	tween.tween_callback(panel.queue_free)


static func centered_text(ci: CanvasItem, text: String, center: Vector2, size: int, color: Color, font: Font = null) -> void:
	if font == null:
		font = UiTheme.font(700)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string(font, center + Vector2(-width / 2.0, size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
