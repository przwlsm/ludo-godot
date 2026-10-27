extends Control
## The player's cup: the two semifinals and the final as match cards, the
## button for their next game, and when the cup ends, the throne and the prize.

const SEAT_COLORS := [Color("#ef4444"), Color("#16a34a"), Color("#f5a400"), Color("#2563eb")]
## The portrait for each bracket seat; seat 0 is you.
const SEAT_PORTRAITS := ["RED", "GREEN", "YELLOW", "BLUE"]


func _ready() -> void:
	var bracket := App.cups.bracket
	if bracket == null:
		App.router.go.call_deferred(App.CUPS)
		return
	var hall: Dictionary = Cups.hall(bracket.hall_id)
	var column := ScreenKit.page(self)
	column.add_child(ScreenKit.header(hall.name, go_back))
	var content := ScreenKit.scroller(column, 16)

	var parts := []
	if bracket.stage() == CupBracket.DONE:
		parts.append(_result(bracket, hall))
	parts.append(ScreenKit.section("Semifinals"))
	parts.append(_match_card("Semifinal 1", bracket, [0, 1], bracket.semi_winners[0], false))
	parts.append(_match_card("Semifinal 2", bracket, [2, 3], bracket.semi_winners[1], false))
	parts.append(ScreenKit.section("Final"))
	var finalists := bracket.finalists()
	parts.append(_match_card("Final", bracket, finalists if not finalists.is_empty() else [-1, -1], bracket.final_winner, true))
	for part in parts:
		content.add_child(part)
	Motion.rise_in(parts, 0.06)

	var action: PressButton
	match bracket.stage():
		CupBracket.SEMI:
			action = PressButton.new("Play semifinal", "primary", "play", 100, UiTheme.TITLE)
			action.pressed.connect(_play)
		CupBracket.FINAL:
			action = PressButton.new("Play the final", "primary", "play", 100, UiTheme.TITLE)
			action.pressed.connect(_play)
		_:
			action = PressButton.new("Back to Royal Road", "primary", "crown", 100, UiTheme.BODY)
			action.pressed.connect(func() -> void:
				App.cups.leave()
				App.router.go(App.CUPS)
			)
	column.add_child(action)


func go_back() -> void:
	if App.cups.active() and App.cups.bracket.stage() == CupBracket.DONE:
		App.cups.leave()
	App.router.go(App.CUPS)


func _play() -> void:
	var setup := MatchSetup.new()
	setup.players = 2
	setup.variant = Cups.VARIANT
	setup.vs_computer = true
	setup.difficulty = MatchSetup.SMART
	App.router.go(App.GAME, {"setup": setup, "cup": true})


func _match_card(title: String, bracket: CupBracket, seats: Array, winner: int, final: bool) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.card(Palette.SURFACE, UiTheme.RADIUS, 8, Palette.GOLD if final else Color.TRANSPARENT))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	card.add_child(column)
	var head := HBoxContainer.new()
	var label := UiTheme.label(title.to_upper(), UiTheme.CAPTION, Palette.GOLD_TEXT if final else Palette.SUBTLE, 800)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(label)
	if seats.has(0) and winner < 0:
		head.add_child(ScreenKit.tag("YOUR GAME", Palette.GOLD, Palette.ON_GOLD, 17))
	column.add_child(head)
	for i in 2:
		column.add_child(_seat_row(bracket, seats[i], winner))
		if i == 0:
			var versus := UiTheme.label("VS", UiTheme.CAPTION, Palette.SUBTLE, 800)
			versus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			column.add_child(versus)
	return card


func _seat_row(bracket: CupBracket, seat: int, winner: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var known := seat >= 0
	var avatar := Control.new()
	avatar.custom_minimum_size = Vector2(56, 56)
	avatar.draw.connect(func() -> void:
		var c := avatar.size / 2.0
		if known and Art.has("avatar_you"):
			Art.paint_portrait(avatar, Art.portrait(SEAT_PORTRAITS[seat], seat == 0), c, 27)
			return
		Smooth.circle(avatar, c, 27, SEAT_COLORS[seat] if known else Palette.SURFACE_HIGH)
		Icon.paint(avatar, ("person" if seat == 0 else "robot") if known else "star", Rect2(c - Vector2(16, 18), Vector2(32, 32)), Palette.ON_COLOR if known else Palette.SUBTLE)
	)
	row.add_child(avatar)
	var name := "Waiting for the semifinals" if not known else ("You" if seat == 0 else bracket.names[seat])
	var label := UiTheme.label(name, UiTheme.BODY if known else UiTheme.CAPTION, Palette.TEXT if known else Palette.SUBTLE, 800 if seat == winner else 600)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	if known and winner >= 0:
		if seat == winner:
			row.add_child(Icon.new("check", 36, Palette.GREEN_FILL))
		else:
			label.add_theme_color_override("font_color", Palette.SUBTLE)
	return row


func _result(bracket: CupBracket, hall: Dictionary) -> Control:
	var placement := bracket.placement()
	var card := CardButton.new(Palette.NAVY_HERO_TOP, 26, Palette.NAVY_HERO_BOTTOM)
	card.enabled = false
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 180)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(stage)
	if placement == 1:
		var rays := ScreenKit.rays(Palette.GOLD, 0.5)
		rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stage.add_child(rays)
	var throne := ThroneArt.new(bracket.hall_id, placement == 1, 170)
	throne.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	stage.add_child(throne)
	stage.resized.connect(func() -> void: throne.position = stage.size / 2.0 - throne.custom_minimum_size / 2.0)
	var titles := ["", "Champion!", "Runner-up", "Out in the semifinal"]
	var title := UiTheme.label(titles[placement], UiTheme.HEADLINE, Palette.GOLD_LIGHT if placement == 1 else Palette.ON_NAVY, 800)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var detail := ["", "The %s throne is yours." % hall.name, "%s won the final." % bracket.names[bracket.final_winner], "%s went on to win the cup." % bracket.names[bracket.final_winner]]
	var line := UiTheme.label(detail[placement], UiTheme.LABEL, Palette.ON_NAVY_MUTED)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(line)
	var paid := App.cups.payout()
	if not paid.is_empty():
		var chips := HBoxContainer.new()
		chips.alignment = BoxContainer.ALIGNMENT_CENTER
		chips.add_theme_constant_override("separation", 12)
		for reward in paid:
			chips.add_child(ScreenKit.tag("+%s %s" % [CurrencyChip.format(reward.amount), "gems" if reward.kind == Reward.GEMS else "coins"], Palette.GOLD, Palette.ON_GOLD, 22))
		column.add_child(chips)
	if placement == 1:
		_celebrate.call_deferred()
	return card


func _celebrate() -> void:
	App.feedback.win()
	var confetti := Confetti.new(size.x)
	add_child(confetti)
	confetti.position = Vector2(size.x / 2.0, -20)
