class_name Cards
## Ready-made card shapes for hub screens, from the Royal Ludo Champions design:
## a small reward card (glowing icon, name, line or bar), a half-width feature
## card (round icon, tag, title, line and footer), a half-width small card, and
## an icon fact. Each is a CardButton; the screen connects `pressed`.


## A small reward card: a glowing icon, a name and a short line (or a bar).
static func mini(icon: String, tint: Color, wash: Color, title: String, line: String, line_color: Color, badge := "", spin := false, progress := -1.0) -> CardButton:
	var card := CardButton.new(Palette.CONTAINER, 15, Color.TRANSPARENT, UiTheme.RADIUS_LG, 0.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.glow(Vector2(0.5, 0), Vector2(0, -20), 170, Color(wash, 0.18))
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var art := Control.new()
	art.custom_minimum_size = Vector2(89, 89)
	art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var turn := {"a": 0.0}
	art.draw.connect(func() -> void:
		var c := art.size / 2.0
		if spin:
			Smooth.circle(art, c, 44, Color(tint, 0.2))
			art.draw_arc(c, 40, turn.a, turn.a + PI * 0.6, 24, Color(tint, 0.6), 4, true)
		Textures.draw_at(art, Textures.soft(), c, 46, Color(tint, 0.35))
		Symbol.paint(art, icon, c, 59, tint, true)
		if badge != "":
			var tag := Rect2(Vector2(art.size.x - 34, -4), Vector2(42, 26))
			Smooth.rounded_rect(art, tag, 13, Palette.PRIMARY_C)
			ScreenKit.centered_text(art, badge, tag.get_center(), 16, Palette.ON_PRIMARY_C, UiTheme.display_font(800))
	)
	column.add_child(art)
	if spin and not UiFeedback.reduced_motion():
		var tween := art.create_tween().set_loops()
		tween.tween_method(func(v: float) -> void:
			turn.a = v
			art.queue_redraw()
		, 0.0, TAU, 10.0)
	var name := Royal.head(title, UiTheme.LABEL_SM, Palette.ON_SURFACE, 800)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.clip_text = true
	column.add_child(name)
	if progress >= 0.0:
		column.add_child(Kit.bar(progress, Palette.GOLD_DIM, 11, Palette.HIGHEST))
	var sub := Royal.caps(line, 17, line_color) if progress < 0.0 else Royal.head(line, 17, line_color, 700)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.clip_text = true
	column.add_child(sub)
	return card


## A half-width card: a round icon and a tag, a title and a line, then a small
## footer with a chevron.
static func feature(icon: String, tint: Color, wash: Color, tag: Control, title: String, line: String, foot_icon: String, foot: String, foot_color: Color) -> CardButton:
	var card := CardButton.new(Palette.CONTAINER, 22, Color.TRANSPARENT, UiTheme.RADIUS_XL, 0.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.glow(Vector2(1, 0), Vector2(-30, 30), 110, Color(wash, 0.22))
	var column := Kit.vbox(4, true)
	card.add_child(column)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	top.add_child(Royal.tile(icon, tint, 59, Color(wash, 0.2), 37, true, true))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(spacer)
	top.add_child(tag)
	column.add_child(Royal.gap(11))
	var name := Royal.head(title, UiTheme.HEAD_SM, Palette.ON_SURFACE, 800)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.custom_minimum_size.x = 60
	column.add_child(name)
	column.add_child(Royal.text(line, UiTheme.BODY_SM, Palette.ON_VARIANT, true))
	column.add_child(Royal.gap(22))
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(bottom)
	var left := Royal.icon_label(foot_icon, Royal.head(foot, UiTheme.LABEL_SM, foot_color, 700), foot_color, 26)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(left)
	bottom.add_child(Symbol.new("chevron_right", 33, Palette.ON_VARIANT))
	return card


## A half-width card with an icon title, a description and a footer.
static func small(icon: String, tint: Color, title: String, line: String, foot: String, foot_color: Color, foot_icon: String) -> CardButton:
	var card := CardButton.new(Palette.CONTAINER, 22, Color.TRANSPARENT, UiTheme.RADIUS_XL, 0.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := Kit.vbox(4, true)
	card.add_child(column)
	column.add_child(Royal.icon_label(icon, Royal.head(title, UiTheme.LABEL_MD, Palette.ON_SURFACE, 800), tint, 41, false, 7))
	column.add_child(Royal.text(line, UiTheme.BODY_SM, Palette.ON_VARIANT, true))
	column.add_child(Royal.gap(15))
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(bottom)
	var left := Royal.head(foot, UiTheme.LABEL_SM, foot_color, 700)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(left)
	bottom.add_child(Symbol.new(foot_icon, 30, Palette.ON_VARIANT))
	return card


## An icon beside a small label over a bold value, aligned left or right.
static func fact(icon: String, tint: Color, label: String, value: String, value_color: Color, right: bool) -> Control:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_END if right else BoxContainer.ALIGNMENT_BEGIN
	row.add_theme_constant_override("separation", 7)
	row.add_child(Symbol.new(icon, 37, tint))
	var texts := Kit.vbox(0)
	var a := Royal.head(label, UiTheme.LABEL_SM, Palette.ON_VARIANT, 700)
	var b := Royal.head(value, UiTheme.LABEL_MD, value_color, 800)
	if right:
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	texts.add_child(a)
	texts.add_child(b)
	row.add_child(texts)
	return row
