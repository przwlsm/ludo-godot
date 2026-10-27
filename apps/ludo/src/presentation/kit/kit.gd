class_name Kit
## The Royal Road design's shared pieces, built in code so every screen is made
## of the same parts: the type styles (small caps labels, rounded titles, body
## text), square initial avatars, coloured icon tiles, the header (avatar or
## back, centred title, a "more" button), section headings, white list cards
## and dark emerald panels. Colours come from Palette; a piece meant for an
## emerald screen takes `dark := true`.

const HEADER_BUTTON := 64.0


# ---------- type ----------

## Small spaced capitals over a title, e.g. "CHOOSE YOUR TABLE".
static func caps(text: String, color := Palette.SUBTLE, size := 17) -> Label:
	var label := UiTheme.label(text.to_upper(), size, color, 800)
	label.add_theme_font_override("font", UiTheme.caps_font())
	return label


## A big rounded title, e.g. "Let's play".
static func title(text: String, size := 44, color := Palette.TEXT) -> Label:
	var label := UiTheme.label(text, size, color, 700)
	label.add_theme_font_override("font", UiTheme.display_font())
	return label


static func body(text: String, size := 22, color := Palette.SUBTLE, wrap := false) -> Label:
	var label := UiTheme.label(text, size, color, 500)
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 60
	return label


## A hall's short name: "Emerald Palace" -> "Emerald", "Hall of Legends" -> "Legend".
static func hall_short(hall: Dictionary) -> String:
	var name: String = hall.name
	if name.begins_with("Hall of "):
		return name.substr(8).trim_suffix("s")
	return name.split(" ")[0]


## Initials of a name: "Arjun Rao" -> "AR", "Neha" -> "NE".
static func initials(name: String) -> String:
	var words := name.strip_edges().split(" ", false)
	if words.is_empty():
		return "?"
	if words.size() == 1:
		return words[0].left(2).to_upper()
	return (words[0].left(1) + words[words.size() - 1].left(1)).to_upper()


# ---------- avatars and tiles ----------

## A rounded-square avatar with the person's initials on their colour; `ring`
## draws a white (or coloured) frame, `online` a green dot at the corner.
static func avatar(name: String, side := 72.0, online := false, ring := Color.TRANSPARENT, fill := Color.TRANSPARENT) -> Control:
	var tile := Control.new()
	tile.custom_minimum_size = Vector2(side, side)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var color := fill if fill.a > 0.0 else Palette.avatar_color(name)
	var text := initials(name)
	tile.draw.connect(func() -> void:
		var r := side * 0.3
		var rect := Rect2(Vector2.ZERO, Vector2(side, side))
		if ring.a > 0.0:
			Smooth.rounded_rect(tile, rect, r, ring)
			rect = rect.grow(-maxf(3.0, side * 0.06))
		Smooth.rounded_rect(tile, rect, r * 0.85, color)
		Smooth.rounded_rect(tile, Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.45)), r * 0.85, Color(1, 1, 1, 0.06))
		ScreenKit.centered_text(tile, text, rect.get_center(), int(side * 0.3), Color.WHITE, UiTheme.font(800))
		if online:
			var dot := Vector2(side - side * 0.08, side - side * 0.08)
			Smooth.circle(tile, dot, side * 0.11, Palette.PAGE_TOP if ring.a <= 0.0 else ring)
			Smooth.circle(tile, dot, side * 0.075, Palette.GREEN_FILL)
	)
	return tile


## A rounded-square tile in a colour with a white icon (or short text) on it.
static func tile(glyph: String, fill: Color, side := 76.0, ink := Color.WHITE) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(side, side)
	node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.draw.connect(func() -> void:
		var rect := Rect2(Vector2.ZERO, node.size)
		Smooth.rounded_rect(node, Rect2(rect.position + Vector2(0, 3), rect.size), side * 0.28, fill.darkened(0.25))
		Smooth.rounded_rect(node, rect, side * 0.28, fill)
		Smooth.rounded_rect(node, Rect2(rect.position + Vector2(side * 0.08, side * 0.06), Vector2(side * 0.84, side * 0.32)), side * 0.18, Color(1, 1, 1, 0.12))
		# Icon names are lowercase; anything else ("AI", "2+", "12") is text.
		if glyph != glyph.to_lower() or not glyph.is_valid_identifier():
			ScreenKit.centered_text(node, glyph, rect.get_center(), int(side * 0.3), ink, UiTheme.font(800))
		else:
			Icon.paint(node, glyph, Rect2(rect.size * 0.27, rect.size * 0.46), ink)
	)
	return node


# ---------- the header ----------

## A square button in the header: the avatar, back, close or "more".
static func header_button(kind: String, dark := false, name := "") -> Control:
	var button := PressButton.new("", "ghost" if dark else "outline", "" if kind == "avatar" else kind, HEADER_BUTTON, 24)
	button.custom_minimum_size = Vector2(HEADER_BUTTON, HEADER_BUTTON)
	button.radius = 20.0
	button.set_kind("ghost" if dark else "outline")
	if kind == "avatar":
		button.set_label(initials(name))
	return button


## The top of a screen: a button on each side and the title in the middle.
## `left` is "avatar", "back" or "close"; `on_left` and `on_more` answer taps
## (an empty Callable hides that button).
static func header(title_text: String, left := "avatar", on_left := Callable(), on_more := Callable(), dark := false) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var left_button := header_button(left, dark, App.profiles.profile.name)
	if on_left.is_valid():
		left_button.pressed.connect(on_left)
	else:
		left_button.modulate.a = 0.0 if left != "avatar" else 1.0
	row.add_child(left_button)
	var label := title(title_text, 32, Palette.EMERALD_TEXT if dark else Palette.TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(label)
	var more := header_button("more", dark)
	if on_more.is_valid():
		more.pressed.connect(on_more)
	else:
		more.modulate.a = 0.0
		more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(more)
	return row


## Caps over a title, with an optional link or count at the right.
static func section(caption: String, heading: String, trailing := "", on_trailing := Callable(), dark := false) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	column.add_child(caps(caption, Palette.EMERALD_MUTED if dark else Palette.SUBTLE, 15))
	var row := HBoxContainer.new()
	column.add_child(row)
	var label := title(heading, 40, Palette.EMERALD_TEXT if dark else Palette.TEXT)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	if trailing != "":
		var link := caps(trailing, Palette.MUTED if not dark else Palette.EMERALD_MUTED, 15)
		link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if on_trailing.is_valid():
			link.mouse_filter = Control.MOUSE_FILTER_STOP
			link.gui_input.connect(func(event: InputEvent) -> void:
				var tap := event as InputEventMouseButton
				if tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
					App.feedback.tap()
					on_trailing.call()
			)
		row.add_child(link)
	return column


# ---------- cards ----------

## A white (or emerald) card that works as a button, with a thin edge.
static func card(dark := false, padding := 18) -> CardButton:
	var card_button := CardButton.new(Palette.EMERALD_CARD if dark else Palette.SURFACE, padding, Palette.EMERALD_CARD.darkened(0.08) if dark else Color.TRANSPARENT, 26, 0.0)
	card_button.highlight(Palette.EMERALD_LINE if dark else Palette.BORDER, 1.5)
	return card_button


## A list row: an icon tile, a title and a hint, and a chevron (or `trailing`).
static func row(glyph: String, fill: Color, heading: String, hint: String, trailing: Control = null, dark := false) -> CardButton:
	var c := card(dark, 16)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(line)
	line.add_child(tile(glyph, fill, 76))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(texts)
	var name := UiTheme.label(heading, UiTheme.BODY - 1, Palette.EMERALD_TEXT if dark else Palette.TEXT, 700)
	name.clip_text = true
	texts.add_child(name)
	if hint != "":
		var sub := body(hint, 19, Palette.EMERALD_MUTED if dark else Palette.SUBTLE)
		sub.clip_text = true
		texts.add_child(sub)
	if trailing == null:
		trailing = Icon.new("next", 26, Palette.SUBTLE)
	trailing.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(trailing)
	return c


## A plain emerald panel (not a button), for stats and showcases.
static func panel(dark := true, radius := 28, padding := 22) -> PanelContainer:
	var node := PanelContainer.new()
	var box := UiTheme.card(Palette.EMERALD_CARD if dark else Palette.SURFACE, radius, 0, Palette.EMERALD_LINE if dark else Palette.BORDER)
	box.set_content_margin_all(padding)
	box.set_border_width_all(2)
	node.add_theme_stylebox_override("panel", box)
	return node


## A small pill with a count, e.g. the red "8" beside FRIENDS.
static func badge(count: int, fill := Palette.DANGER) -> Control:
	var tag := ScreenKit.tag(str(count), fill, Color.WHITE, 14)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return tag


## A thin progress bar: a track with a filled part, in gold by default.
static func bar(value: float, fill := Palette.GOLD, height := 10.0, track := Color.TRANSPARENT) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(0, height)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.draw.connect(func() -> void:
		var back := track if track.a > 0.0 else Palette.TRACK
		Smooth.rounded_rect(node, Rect2(Vector2.ZERO, node.size), height / 2.0, back)
		if value > 0.0:
			Smooth.rounded_rect(node, Rect2(Vector2.ZERO, Vector2(maxf(height, node.size.x * clampf(value, 0.0, 1.0)), node.size.y)), height / 2.0, fill)
	)
	return node


## A full-screen page column with the standard margins.
static func page(screen: Control, top := 14, bottom := 10) -> VBoxContainer:
	var column := ScreenKit.page(screen, 26, top, bottom)
	column.add_theme_constant_override("separation", 18)
	return column


## Fades a list of controls in, one after another (or all at once with
## reduced motion on).
static func reveal(controls: Array) -> void:
	if App.preferences.get_flag("reduced_motion"):
		return
	Motion.rise_in(controls, 0.045)
