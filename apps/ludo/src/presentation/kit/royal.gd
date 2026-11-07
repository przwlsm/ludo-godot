class_name Royal
## The Royal Ludo Champions design's small repeated pieces, sized in CSS
## pixels x UiTheme.CSS_PX: Sora headlines and labels, Outfit text, rounded
## tags, icon tiles, section headers, the juicy gold call-to-action button and
## the little info chips inside cards.


## A headline, label or number in Sora.
static func head(text: String, size := UiTheme.HEAD_SM, color := Palette.ON_SURFACE, weight := 800) -> Label:
	return UiTheme.display_label(text, size, color, weight)


## Spaced Sora capitals (the design's uppercase tracking-wider labels).
static func caps(text: String, size := UiTheme.LABEL_SM, color := Palette.ON_VARIANT) -> Label:
	var l := UiTheme.display_label(text.to_upper(), size, color, 800)
	l.add_theme_font_override("font", UiTheme.caps_font())
	return l


## Body text in Outfit; `wrap` lets it run onto more lines.
static func text(value: String, size := UiTheme.BODY_SM, color := Palette.ON_VARIANT, wrap := false, weight := 400) -> Label:
	var l := UiTheme.label(value, size, color, weight)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 60
	else:
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


## An icon and a label side by side.
static func icon_label(icon: String, label: Control, color: Color, icon_size := 26.0, filled := false, gap := 4) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", gap)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(Symbol.new(icon, icon_size, color, filled))
	row.add_child(label)
	return row


## A rounded-full tag, e.g. "HALL IV · ACTIVE", "#4" or "70% OFF".
static func tag(value: String, fill: Color, ink: Color, size := UiTheme.LABEL_SM, icon := "", caps_text := true) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := UiTheme.card(fill, UiTheme.PILL, 0)
	box.content_margin_left = 15
	box.content_margin_right = 15
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", box)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var label := caps(value, size, ink) if caps_text else head(value, size, ink)
	if icon != "":
		panel.add_child(icon_label(icon, label, ink, size * 1.2, true))
	else:
		panel.add_child(label)
	return panel


## A coloured tile with an icon: `round` for a circle, else a rounded square.
static func tile(icon: String, tint: Color, side := 89.0, fill := Color.TRANSPARENT, icon_size := 0.0, filled := true, round := false, glow := 0.0) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(side, side)
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := fill if fill.a > 0.0 else Color(tint, 0.2)
	var glyph := icon_size if icon_size > 0.0 else side * 0.55
	node.draw.connect(func() -> void:
		var rect := Rect2(Vector2.ZERO, node.size)
		Smooth.rounded_rect(node, rect, side / 2.0 if round else 30.0, back)
		if glow > 0.0:
			Textures.draw_at(node, Textures.soft(), rect.get_center(), glyph * 0.9, Color(tint, glow))
		Symbol.paint(node, icon, rect.get_center(), glyph, tint, filled)
	)
	return node


## A section header: bold uppercase caption with something at the right
## (`trailing` text, with an optional icon), tappable when `on_tap` is given.
static func section(title: String, trailing := "", color := Palette.SECONDARY, icon := "", on_tap := Callable(), title_size := UiTheme.LABEL_MD) -> Control:
	var row := HBoxContainer.new()
	var label := caps(title, title_size, Palette.ON_SURFACE)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	if trailing != "":
		var right := head(trailing, UiTheme.LABEL_SM, color, 700)
		var link: Control = icon_label(icon, right, color, 26) if icon != "" else right
		link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if on_tap.is_valid():
			link.mouse_filter = Control.MOUSE_FILTER_STOP
			link.gui_input.connect(func(event: InputEvent) -> void:
				var tap := event as InputEventMouseButton
				if tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
					UiFeedback.tap()
					on_tap.call()
			)
		row.add_child(link)
	return row


## The juicy gold call to action: a gold face on its brown shelf, uppercase
## Sora, an icon at each end; the right one pulses.
static func gold_button(value: String, left_icon := "play_arrow", right_icon := "", height := 111.0, font_size := UiTheme.HEAD_SM, radius := float(UiTheme.RADIUS_LG)) -> PressButton:
	var button := PressButton.new(value.to_upper(), "primary", left_icon, height, font_size)
	button.radius = radius
	button.set_kind("primary")
	if right_icon != "":
		var spark := Symbol.new(right_icon, font_size * 1.1, Palette.ON_SECONDARY_C)
		button.append(spark)
		if not UiFeedback.reduced_motion():
			var pulse := spark.create_tween().set_loops()
			pulse.tween_property(spark, "modulate:a", 0.45, 0.6)
			pulse.tween_property(spark, "modulate:a", 1.0, 0.6)
	return button


## A small rounded block inside a card: a muted label on the left and a bold
## value on the right (the design's "Opponents · 2 to 8 AI").
static func info_chip(label: String, value: String, value_color := Palette.ON_SURFACE) -> PanelContainer:
	var panel := PanelContainer.new()
	var box := UiTheme.card(Color(Palette.HIGH, 0.7), UiTheme.RADIUS_LG, 0)
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.content_margin_top = 15
	box.content_margin_bottom = 15
	panel.add_theme_stylebox_override("panel", box)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(row)
	var left := head(label, UiTheme.LABEL_SM, Palette.ON_VARIANT, 700)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	row.add_child(head(value, UiTheme.LABEL_SM, value_color, 800))
	return panel


## A rectangle with only its top (or bottom) corners rounded, e.g. the image
## panel at the top of a card.
static func half_rounded(ci: CanvasItem, rect: Rect2, radius: float, color: Color, top := true) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.corner_detail = 12
	box.anti_aliasing = true
	if top:
		box.corner_radius_top_left = int(radius)
		box.corner_radius_top_right = int(radius)
	else:
		box.corner_radius_bottom_left = int(radius)
		box.corner_radius_bottom_right = int(radius)
	ci.draw_style_box(box, rect)


## A vertical gap.
static func gap(height: float) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(0, height)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node
