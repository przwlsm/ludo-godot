class_name ChallengePanel
extends VBoxContainer
## The result of a friend's challenge: your time against theirs. Challenges
## pay no acorns (any level can be played this way), so the card is about the
## race: "Challenge back" sends the same level with your time.

signal share_pressed
signal home_pressed

var _note: Label


func _init(yours: int, theirs: int) -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 0)
	var won := yours <= theirs
	var top := Control.new()
	top.custom_minimum_size = Vector2(0, 120)
	add_child(top)
	var ribbon := Ribbon.new("YOU WIN!" if won else "SOLVED!", Tones.FOREST if won else Tones.WOOD, 116, Fonts.HUGE)
	ribbon.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	ribbon.offset_left = -290
	ribbon.offset_right = 290
	ribbon.offset_bottom = 116
	top.add_child(ribbon)
	var frame := Card.panel(Card.wood_frame(26))
	add_child(frame)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	frame.add_child(body)
	var times := HBoxContainer.new()
	times.add_theme_constant_override("separation", 16)
	body.add_child(times)
	times.add_child(_time_tile("YOU", yours, won))
	times.add_child(_time_tile("YOUR FRIEND", theirs, not won))
	var text := "Faster than your friend. Send it back and see if they can catch up!" if won else "Your friend was %s quicker. Try another, or challenge them back." % Challenge.time_text(yours - theirs)
	_note = UiTheme.label(text, Fonts.SMALL, Palette.INK_SOFT, false, 600)
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.accessibility_live = AccessibilityServer.LIVE_POLITE
	body.add_child(_note)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	body.add_child(buttons)
	var home := RoundButton.new("home", Tones.CREAM, 104, "", "Home")
	home.pressed.connect(func() -> void: home_pressed.emit())
	buttons.add_child(home)
	var back := CandyButton.new("CHALLENGE BACK", Tones.FOREST, "share", 104)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(func() -> void: share_pressed.emit())
	buttons.add_child(back)
	ready.connect(func() -> void:
		ribbon.unfurl(0.1)
		if won:
			UiFeedback.reward()
		back.attract())


## Shows a line under the times (e.g. "Copied!").
func say(text: String) -> void:
	if text != "":
		_note.text = text


func _time_tile(caption: String, seconds: int, best: bool) -> PanelContainer:
	var tile := Card.panel(Card.warm(18))
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 2)
	tile.add_child(column)
	var label := UiTheme.label(caption, Fonts.TINY, Palette.ACCENT, false, 800)
	label.add_theme_font_override("font", Fonts.caps(800, 3))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	var time := UiTheme.label(Challenge.time_text(seconds), Fonts.TITLE, Palette.FOREST if best else Palette.INK, true, 700)
	time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(time)
	return tile
