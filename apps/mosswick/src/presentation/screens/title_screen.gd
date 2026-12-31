extends Control
## The title screen (Figma "Dawn Village" splash): the painting under a dawn
## haze, a hanging lantern over the Mosswick wordmark, one line of story and
## "Tap to begin". A tap anywhere opens the Village.

const STORY := "The kettle is humming, and the cobblestones wake. Piece together the secret overgrown gardens."

var _leaving := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_input)
	var backdrop := Backdrop.new(RoundedPicture.load_texture(App.TITLE_ART), [
		[0.0, Color(Palette.PAGE, 0.92)],
		[0.38, Color(Palette.PAGE, 0.72)],
		[0.6, Color(Palette.PAGE, 0.18)],
		[0.7, Color(Palette.PAGE, 0.25)],
		[0.82, Color(Palette.PAGE, 0.84)],  # the small print under the button
		[1.0, Color(Palette.PAGE, 0.94)],
	])
	add_child(backdrop)
	backdrop.breathe()
	var page := MarginContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		page.add_theme_constant_override("margin_" + side, int(Palette.GUTTER))
	page.add_theme_constant_override("margin_top", 40)
	page.add_theme_constant_override("margin_bottom", 48)
	add_child(page)
	var column := VBoxContainer.new()
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 0)
	page.add_child(column)
	column.add_child(_top_row())
	column.add_child(_spacer())
	var crest := _crest()
	column.add_child(crest)
	column.add_child(_spacer())
	var bottom := _bottom()
	column.add_child(bottom)
	Motion.rise_in([crest, bottom], 0.12, 0.15)


func go_back() -> void:
	get_tree().quit()


func _top_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var chapter := App.campaign.chapter_of(App.campaign.current_level())
	row.add_child(Chip.new("Dawn · Chapter %d" % chapter, "leaf", Palette.CARD, Palette.ACCENT, Fonts.TINY, true))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(gap)
	var music := RoundButton.new("music", Tones.WHITE, 80, "", "Music")
	music.active = App.preferences.flag("music")
	music.accessibility_description = "On" if music.active else "Off"
	music.pressed.connect(func() -> void:
		var on := not App.preferences.flag("music")
		App.preferences.set_value("music", on)
		music.active = on
		music.accessibility_description = "On" if on else "Off")
	row.add_child(music)
	return row


## Lantern, wordmark, subtitle and the story leaf.
func _crest() -> VBoxContainer:
	var crest := VBoxContainer.new()
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest.alignment = BoxContainer.ALIGNMENT_CENTER
	crest.add_theme_constant_override("separation", 6)
	var lantern := HangingLantern.new(124)
	lantern.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	crest.add_child(lantern)
	var wordmark := StackedTitle.new("Mosswick", 104, [
		[Vector2(0, 16), Color(Palette.TERRACOTTA, 0.55)],
		[Vector2(0, 9), Palette.FOREST],
		[Vector2.ZERO, Color("#FFF8EC")],
	])
	wordmark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	crest.add_child(wordmark)
	crest.add_child(_subtitle())
	var story_gap := Control.new()
	story_gap.custom_minimum_size = Vector2(0, 40)
	story_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest.add_child(story_gap)
	crest.add_child(_story())
	if not UiFeedback.reduced_motion():
		wordmark.ready.connect(func() -> void: _float(wordmark), CONNECT_ONE_SHOT)
	return crest


func _subtitle() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	for i in 3:
		if i == 1:
			var text := UiTheme.label("PUZZLE VILLAGE", Fonts.SMALL, Palette.ACCENT, false, 800)
			text.add_theme_font_override("font", Fonts.caps(800, 6))
			row.add_child(text)
		else:
			var line := ColorRect.new()
			line.color = Color(Palette.ACCENT, 0.6)
			line.custom_minimum_size = Vector2(38, 4)
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(line)
	return row


## The story card with a little leaf crest on its top edge.
func _story() -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.custom_minimum_size = Vector2(0, 170)
	var card := PanelContainer.new()
	var style := Card.cream(26)
	style.bg_color = Color(Palette.CARD, 0.9)
	style.set_corner_radius_all(52)
	style.content_margin_top = 40
	card.add_theme_stylebox_override("panel", style)
	card.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	card.offset_left = 36
	card.offset_right = -36
	card.offset_top = 30
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(card)
	var text := UiTheme.label(STORY, Fonts.SMALL + 1, Palette.INK, false, 600)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(text)
	var crest := RoundButton.new("sprout", Tones.PEACH, 64, "", "")
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest.focus_mode = Control.FOCUS_NONE
	crest.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	crest.offset_left = -37
	crest.offset_right = 37
	holder.add_child(crest)
	return holder


func _bottom() -> VBoxContainer:
	var bottom := VBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_theme_constant_override("separation", 22)
	var begin := CandyButton.new("Tap to begin", Tones.LEAF, "play", 112)
	begin.font_size = Fonts.HEADING + 2
	begin.pressed.connect(_begin)
	bottom.add_child(begin)
	begin.ready.connect(begin.attract, CONNECT_ONE_SHOT)
	var notes := HBoxContainer.new()
	notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	notes.alignment = BoxContainer.ALIGNMENT_CENTER
	notes.add_theme_constant_override("separation", 14)
	var lamps := App.wallet.lamps
	notes.add_child(_note("lamp", Palette.HONEY_DARK, "%d hint lamp%s" % [lamps, "" if lamps == 1 else "s"]))
	var dot := UiTheme.label("•", Fonts.TINY, Palette.INK_FAINT)
	notes.add_child(dot)
	notes.add_child(_note("sprout", Palette.FOREST, _level_text()))
	bottom.add_child(notes)
	if App.account.configured():
		bottom.add_child(_account_link())
	var friends := TextLink.new("Got a code from a friend?", func() -> void:
		_leaving = true
		App.router.go(App.FRIENDS, {"back": App.TITLE}))
	bottom.add_child(friends)
	return bottom


## Returning players sign in here to bring their village to this phone.
func _account_link() -> Button:
	var link := Button.new()
	link.flat = true
	link.focus_mode = Control.FOCUS_ACCESSIBILITY
	var signed_in := App.account.signed_in()
	var who := App.account.profile_name() if App.account.profile_name() != "" else App.account.email()
	link.text = ("Signed in as %s" % who) if signed_in else "Played before? Sign in"
	link.add_theme_font_override("font", Fonts.body(800))
	link.add_theme_font_size_override("font_size", Fonts.SMALL)
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		link.add_theme_color_override(state, Palette.FOREST)
	link.custom_minimum_size.y = 64
	link.pressed.connect(func() -> void:
		UiFeedback.tap()
		_leaving = true
		App.router.go(App.ACCOUNT, {"mode": "sign_in" if not signed_in else "", "back": App.TITLE}))
	return link


func _note(icon: String, color: Color, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 8)
	row.add_child(IconView.new(icon, color, 28))
	row.add_child(UiTheme.label(text, Fonts.TINY, Palette.INK_SOFT, false, 800))
	return row


func _level_text() -> String:
	var level := App.campaign.current_level()
	return "Village · Level %d" % (level + 1)


func _float(control: Control) -> void:
	var tween := control.create_tween().set_loops()
	tween.tween_property(control, "position:y", -6.0, 1.6).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(control, "position:y", 6.0, 1.6).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		UiFeedback.tap()
		_begin()


func _begin() -> void:
	if _leaving:
		return
	_leaving = true
	var next := App.VILLAGE if App.preferences.flag("onboarded") else App.STORY
	if App.needs_welcome():
		App.router.go(App.WELCOME, {"then": next})
	else:
		App.router.go(next)


func _spacer() -> Control:
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return spacer
