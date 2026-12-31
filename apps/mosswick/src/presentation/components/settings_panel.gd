class_name SettingsPanel
extends PanelContainer
## Settings (Figma "Settings Dialog", spec §11) in a wooden frame: one cream
## pill per option with its icon and a leaf toggle, the board theme picker
## with live previews, Replay story, and Privacy / Credits / Restore. Every
## change is saved at once and an open puzzle follows it.

signal done

## [preference key, icon, title, explanation]
const TOGGLES := [
	["music", "music", "Music", "Soft village tunes."],
	["sound", "lamp", "Sound effects", "Taps, leaves and cheers."],
	["haptics", "sprout", "Vibration", "Feel taps, pieces, leaves, rule breaks and wins."],
	["tap_places", "play", "Tap places a piece", "Taps switch between empty and piece; drag to lay leaves."],
	["auto_mark", "leaf", "Auto leaves", "Placing a piece lays leaves where nothing else can go."],
	["show_conflicts", "close", "Show rule breaks", "Highlight pieces that share a line or patch, or touch."],
	["region_patterns", "eye", "Colour patterns", "A faint pattern in every patch, for colour-blind players."],
	["reduced_motion", "snow", "Reduced motion", "Calmer screens: no bouncing, waves or drifting motes."],
]
const PRIVACY := "Guests: Mosswick keeps your progress, acorns and settings on this phone only and sends nothing anywhere. With an account: your email, keeper name, avatar and a copy of your save are stored on our server (Supabase) so you can restore them, plus your invite code, your friends and your daily puzzle times (friends see your name, avatar and times). Sign out or delete your account any time."
const CREDITS := "Made for Mosswick. Fonts: Comfortaa and Nunito (SIL Open Font License). Mosscaps, red pandas, board and icons drawn for Mosswick."

var _swatches: Array[ThemeSwatch] = []
var _info: Label


func _init() -> void:
	add_theme_stylebox_override("panel", Card.wood_frame(26))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	add_child(column)
	var top := HBoxContainer.new()
	var ribbon := Ribbon.new("Settings", Tones.TERRACOTTA, 88, Fonts.TITLE - 6)
	ribbon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(ribbon)
	var close := RoundButton.new("close", Tones.BERRY, 80, "", "Close")
	close.pressed.connect(func() -> void: done.emit())
	top.add_child(close)
	column.add_child(top)
	ready.connect(ribbon.unfurl.bind(0.1))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(0, 760)
	# On a short screen the list shrinks, so the title and close stay in view.
	var fit := func() -> void: scroll.custom_minimum_size.y = clampf(get_viewport_rect().size.y - 640.0, 260.0, 760.0)
	ready.connect(func() -> void:
		fit.call()
		get_viewport().size_changed.connect(fit), CONNECT_ONE_SHOT)
	TouchScroll.enable(scroll)
	column.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 14)
	scroll.add_child(body)
	for entry: Array in TOGGLES:
		body.add_child(_toggle_row(entry[0], entry[1], entry[2], entry[3]))
	if App.daily_reminder.available():
		body.add_child(_toggle_row("reminders", "calendar", "Daily reminder", "One gentle note in the evening when today's puzzle is ready."))
	body.add_child(_heading("Board theme"))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 12)
	body.add_child(flow)
	var current := App.board_theme().name
	for board_theme: BoardTheme in App.board_themes():
		var swatch := ThemeSwatch.new(board_theme, board_theme.name == current)
		if not App.can_use_theme(board_theme):
			swatch.locked_price = App.price_of(board_theme.product)
			swatch.accessibility_description = "Locked. Buy it in the Market for %s" % swatch.locked_price
			swatch.pressed.connect(func() -> void:
				done.emit()
				App.router.go(App.MARKET))
		else:
			swatch.pressed.connect(_choose_theme.bind(board_theme.name))
		_swatches.append(swatch)
		flow.add_child(swatch)
	var people := HBoxContainer.new()
	people.add_theme_constant_override("separation", 12)
	column.add_child(people)
	var account := CandyButton.new("Account" if App.account.signed_in() else "Back up", Tones.SKY, "user", 96)
	account.font_size = Fonts.BODY
	account.accessibility_name = "Account" if App.account.signed_in() else "Back up your village"
	account.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	account.custom_minimum_size.x = 0
	account.pressed.connect(func() -> void:
		done.emit()
		App.router.go(App.ACCOUNT))
	people.add_child(account)
	var friends := CandyButton.new("Friends", Tones.HONEY, "friends", 96)
	friends.font_size = Fonts.BODY
	friends.accessibility_name = "Friends: invite friends, enter a code"
	friends.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	friends.custom_minimum_size.x = 0
	friends.pressed.connect(func() -> void:
		done.emit()
		App.router.go(App.FRIENDS))
	people.add_child(friends)
	var replays := HBoxContainer.new()
	replays.add_theme_constant_override("separation", 12)
	column.add_child(replays)
	var story := CandyButton.new("Story", Tones.TERRACOTTA, "book", 96)
	story.font_size = Fonts.BODY
	story.accessibility_name = "Replay the story"
	story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	story.custom_minimum_size.x = 0
	story.pressed.connect(func() -> void:
		done.emit()
		App.router.go(App.STORY))
	replays.add_child(story)
	var tutorial := CandyButton.new("Tutorial", Tones.LEAF, "sprout", 96)
	tutorial.font_size = Fonts.BODY
	tutorial.accessibility_name = "Replay the tutorial"
	tutorial.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tutorial.custom_minimum_size.x = 0
	tutorial.pressed.connect(func() -> void:
		done.emit()
		App.router.go(App.TUTORIAL))
	replays.add_child(tutorial)
	var links := HBoxContainer.new()
	links.add_theme_constant_override("separation", 12)
	column.add_child(links)
	for entry: Array in [["Privacy", PRIVACY], ["Credits", CREDITS], ["Restore", ""]]:
		var link := CandyButton.new(entry[0], Tones.WOOD, "", 76)
		link.font_size = Fonts.SMALL
		link.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		link.custom_minimum_size.x = 0
		link.pressed.connect(_show_info.bind(entry[0], entry[1]))
		links.add_child(link)
	_info = UiTheme.label("", Fonts.TINY, Palette.INK_SOFT, false, 600)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_info.accessibility_live = AccessibilityServer.LIVE_POLITE
	column.add_child(_info)
	var version := UiTheme.label("Mosswick v%s" % ProjectSettings.get_setting("application/config/version", "0.1.0"), Fonts.TINY - 2, Palette.INK_FAINT, false, 700)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(version)


func _show_info(title: String, text: String) -> void:
	if title == "Restore":
		if App.billing.is_available():
			App.billing.restore()
			text = "Asking the Play Store for your purchases..."
		else:
			text = "Purchases open with the Play Store release. Nothing to restore yet."
	_info.text = text


func _choose_theme(theme_name: String) -> void:
	App.preferences.set_value("board_theme", theme_name)
	for swatch in _swatches:
		swatch.chosen = swatch.board_theme.name == theme_name
		if swatch.chosen and not UiFeedback.reduced_motion():
			Motion.pop(swatch, 1.08)


func _toggle_row(key: String, icon: String, title: String, explanation: String) -> PanelContainer:
	var pill := Card.panel(Card.pill(Palette.CARD_WARM, 18, 14))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	pill.add_child(row)
	var disc := RoundButton.new(icon, Tones.PEACH, 72, "", "")
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.focus_mode = Control.FOCUS_NONE
	disc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(disc)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	texts.add_child(UiTheme.label(title, Fonts.BODY, Palette.INK, false, 800))
	var note := UiTheme.label(explanation, Fonts.TINY - 1, Palette.INK_SOFT, false, 600)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(note)
	row.add_child(texts)
	var toggle := PillToggle.new(App.preferences.flag(key), title)
	toggle.accessibility_description = explanation
	toggle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toggle.toggled.connect(func(on: bool) -> void:
		App.preferences.set_value(key, on)
		if key == "haptics" and on:
			UiFeedback.haptic("hello"))  # a sample, so the player feels what they turned on
	row.add_child(toggle)
	return pill


func _heading(text: String) -> Label:
	var label := UiTheme.label(text.to_upper(), Fonts.TINY, Palette.WOOD, false, 800)
	label.add_theme_font_override("font", Fonts.caps(800, 3))
	return label
