extends Control
## Settings: the player's card (Manage edits the name), then grouped rows.
## Game & display: board style, appearance, language, high contrast, reduced
## motion. Sound & privacy: sounds, vibration, shake to roll, fast moves, ad
## privacy, how to play and how the dice work. Each row shows its value at
## the right and changes it on a tap.

var _content: VBoxContainer


func _ready() -> void:
	var column := Kit.page(self, 14, 16)
	column.add_child(Kit.header("Settings", "back", go_back))
	var scroll := ScreenKit.scroller(column, 18)
	_content = scroll
	_fill()


func go_back() -> void:
	App.router.go(App.PROFILE)


func _fill() -> void:
	for child in _content.get_children():
		child.queue_free()
	var profile := App.profiles.profile
	var account := Kit.card(false, 18)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	account.add_child(line)
	line.add_child(Kit.avatar(profile.name, 84))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(texts)
	texts.add_child(UiTheme.label(profile.name, UiTheme.BODY, Palette.TEXT, 700))
	texts.add_child(Kit.body("Player ID · %s" % ProfileScreen.player_id(), 19))
	var manage := Kit.caps("Manage", Palette.GREEN, 15)
	manage.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(manage)
	account.pressed.connect(func() -> void:
		Sheet.name_entry(self, "Edit your name", "Save", func(name: String) -> void:
			App.profiles.rename(name)
			_fill()
		)
	)
	_content.add_child(account)

	var prefs := App.preferences
	var flat := profile.table == Cosmetics.CLASSIC_TABLE
	_group("Game & display", [
		["3D", "Board style", "Flat board" if flat else "3D board", func() -> void:
			App.profiles.equip(Cosmetics.DEFAULT_TABLE if flat else Cosmetics.CLASSIC_TABLE)
			_fill()],
		["◐", "Appearance", {"system": "Phone setting", "day": "Light", "night": "Dark"}[prefs.appearance()], func() -> void:
			var order := ["day", "night", "system"]
			prefs.set_appearance(order[(order.find(prefs.appearance()) + 1) % order.size()])
			_fill()],
		["A", "Language", "English", func() -> void: ScreenKit.toast(self, "More languages are on the way", "globe")],
		["◒", "High contrast", "On" if prefs.get_flag("high_contrast") else "Off", _flip.bind("high_contrast")],
		["~", "Reduced motion", "On" if prefs.get_flag("reduced_motion") else "Off", _flip.bind("reduced_motion")],
	])
	_group("Sound & privacy", [
		["S", "Game sounds", "On" if prefs.get_flag("sound") else "Off", _flip.bind("sound")],
		["V", "Vibration", "On" if prefs.get_flag("haptics") else "Off", _flip.bind("haptics")],
		["~", "Shake to roll", "On" if prefs.get_flag("shake_to_roll") else "Off", _flip.bind("shake_to_roll")],
		["»", "Fast moves", "On" if prefs.get_flag("fast_moves") else "Off", _flip.bind("fast_moves")],
		["P", "Ad privacy", "Review", func() -> void: Sheet.text_page(self, "Ad privacy", [
			["No ads, no tracking", "Royal Road shows no ads and sends nothing about you anywhere. Your progress is saved only on this phone."],
		])],
		["?", "How to play", "", func() -> void: Sheet.text_page(self, "How to play", [
			["Leave your yard", "Roll a six to bring a coin onto the board, and take another roll."],
			["Race home", "Move round the board and up your colour's home column. Exact rolls are needed to finish."],
			["Capture", "Land on a rival's coin to send it back to its yard, and roll again. Star squares are safe."],
			["Win", "Bring every coin home first (or one or two coins, in Quick)."],
		])],
		["!", "How our dice work", "", func() -> void: Sheet.text_page(self, "How our dice work", [
			["Secure random", "Every roll comes from the phone's secure random source. The computer gets no better rolls than you."],
			["Cosmetic only", "Dice finishes change how a dice looks, never what it rolls."],
		])],
	])
	var footer := Kit.caps("Royal Road · version %s" % ProjectSettings.get_setting("application/config/version", "2.0.0"), Palette.SUBTLE, 13)
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_content.add_child(footer)


func _flip(key: String) -> void:
	App.preferences.set_flag(key, not App.preferences.get_flag(key))
	_fill()


## A caption over a white card of rows: [tile text, title, value, on_tap].
func _group(caption: String, rows: Array) -> void:
	_content.add_child(Kit.caps(caption, Palette.SUBTLE, 14))
	var panel := Kit.panel(false, 26, 0)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	panel.add_child(list)
	for i in rows.size():
		var spec: Array = rows[i]
		var button := Button.new()
		button.custom_minimum_size.y = 100
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_PASS
		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 18
		row.offset_right = -22
		row.add_theme_constant_override("separation", 18)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(row)
		row.add_child(Kit.tile(spec[0], Palette.SURFACE_HIGH, 60, Palette.TEXT))
		var title := UiTheme.label(spec[1], UiTheme.BODY - 3, Palette.TEXT, 600)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(title)
		var value := Kit.body((spec[2] + "  ›") if spec[2] != "" else "›", 19)
		value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(value)
		var tap: Callable = spec[3]
		button.pressed.connect(func() -> void:
			App.feedback.tap()
			tap.call()
		)
		list.add_child(button)
		if i < rows.size() - 1:
			var line := ColorRect.new()
			line.color = Palette.LINE
			line.custom_minimum_size.y = 1.5
			list.add_child(line)
	_content.add_child(panel)
