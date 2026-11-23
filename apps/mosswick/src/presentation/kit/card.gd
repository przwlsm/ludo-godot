class_name Card
## Panel styles from the Figma screens: a white card with a peach edge and a
## soft shadow, a warm peach inset, a peach pill, and a wood frame around a
## cream interior.


static func cream(padding := 32.0) -> StyleBoxFlat:
	var box := _box(Palette.CARD, Palette.RADIUS, padding, Color(0.45, 0.22, 0.1, 0.10))
	box.set_border_width_all(2)
	box.border_color = Palette.CARD_LINE
	return box


## A fully rounded peach capsule (chips, level labels, setting rows).
static func pill(color := Palette.CARD_PEACH, h_padding := 24.0, v_padding := 8.0) -> StyleBoxFlat:
	var box := _box(color, 999.0, 0.0, Color(0, 0, 0, 0))
	box.content_margin_left = h_padding
	box.content_margin_right = h_padding
	box.content_margin_top = v_padding
	box.content_margin_bottom = v_padding
	return box


static func warm(padding := 24.0) -> StyleBoxFlat:
	return _box(Palette.CARD_WARM, Palette.RADIUS_SMALL, padding, Color(0, 0, 0, 0))


static func wood_frame(padding := 30.0) -> StyleBoxFlat:
	var box := _box(Palette.CARD, Palette.RADIUS + 8.0, padding, Color(0.3, 0.12, 0.05, 0.3))
	box.set_border_width_all(14)
	box.border_width_bottom = 22
	box.border_color = Palette.WOOD
	return box


static func panel(style: StyleBox) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style)
	return panel


static func _box(color: Color, radius: float, padding: float, shadow: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(int(radius))
	box.corner_detail = 12
	box.anti_aliasing = true
	box.set_content_margin_all(padding)
	if shadow.a > 0.0:
		box.shadow_color = shadow
		box.shadow_size = 24
		box.shadow_offset = Vector2(0, 10)
	return box
