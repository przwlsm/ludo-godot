extends Control
## The daily puzzle (Figma "Daily Puzzle Calendar", spec §6): the streak, this
## month's calendar, Play today, friends' times today, the monthly
## milestones and streak freezes.

var _frame: HubFrame
var _sheet: Sheet


func _ready() -> void:
	App.daily.refresh()
	_frame = HubFrame.new("Daily", App.DAILY)
	_frame.header.lamps_pressed.connect(func() -> void: App.router.go(App.MARKET))
	add_child(_frame)
	var ribbon := Ribbon.new("DAILY PUZZLE", Tones.WOOD, 96, Fonts.HEADING)
	_frame.body.add_child(ribbon)
	ribbon.ready.connect(ribbon.unfurl.bind(0.15), CONNECT_ONE_SHOT)
	_frame.body.add_child(_streak_card())
	_frame.body.add_child(MonthCalendar.new(App.daily.today()))
	_frame.body.add_child(_actions())
	if App.account.configured():
		_frame.body.add_child(FriendTimes.new(App.daily.today()))
		if App.account.signed_in():
			_frame.body.add_child(FriendLeague.new(App.daily.today()))
	_frame.body.add_child(_milestones())
	_frame.rise_in()


func go_back() -> void:
	if _frame.close_sheet():
		return
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.dismiss()
	else:
		App.router.go(App.VILLAGE)


func _streak_card() -> PanelContainer:
	var card := Card.panel(Card.cream(26))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	card.add_child(row)
	var streak := App.daily.streak()
	var glowing := App.daily.is_solved(App.daily.today())
	var flame := RoundButton.new("flame", Tones.HONEY if streak > 0 else Tones.CREAM, 104, "", "")
	flame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flame.focus_mode = Control.FOCUS_NONE
	row.add_child(flame)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	var title := "%d day streak!" % streak if streak > 0 else "Start a streak"
	texts.add_child(UiTheme.label(title, Fonts.HEADING, Palette.INK, true, 700))
	var note := "You're glowing today!" if glowing else ("Solve today to keep it glowing." if streak > 0 else "One calm puzzle a day.")
	texts.add_child(UiTheme.label(note, Fonts.SMALL, Palette.INK_SOFT, false, 700))
	row.add_child(texts)
	var pay := App.economy.daily_pay(streak + (0 if glowing else 1))
	var reward := Chip.new("+%d" % pay if not glowing else "Done", "acorn" if not glowing else "check", Palette.CARD_PEACH, Palette.WOOD, Fonts.SMALL)
	reward.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(reward)
	return card


func _milestones() -> PanelContainer:
	var card := Card.panel(Card.cream(26))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)
	var today := App.daily.today()
	var count := App.daily.solved_in_month(today)
	var milestones: Array = App.economy.daily_milestones
	var goal: int = milestones[-1][0]
	column.add_child(SectionTitle.new("chest", "Monthly milestones", "%d / %d days" % [mini(count, goal), goal], Palette.HONEY_DARK))
	column.add_child(Meter.new(float(count) / goal, Palette.FOREST, Palette.CARD_LINE, 18))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	column.add_child(grid)
	for milestone: Array in milestones:
		grid.add_child(_milestone_tile(milestone[0], milestone[1], count, App.daily.milestone_claimed(today, milestone[0])))
	return card


func _milestone_tile(days: int, acorns: int, count: int, claimed: bool) -> PanelContainer:
	var tile := Card.panel(Card.warm(18))
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	tile.add_child(row)
	row.add_child(IconView.new("check" if claimed else "chest", Palette.FOREST if claimed else Palette.HONEY_DARK, 44))
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 0)
	texts.add_child(UiTheme.label("Day %d chest" % days, Fonts.SMALL, Palette.INK, false, 800))
	var note := "Collected +%d" % acorns if claimed else ("+%d acorns · %d to go" % [acorns, days - count])
	texts.add_child(UiTheme.label(note, Fonts.TINY - 1, Palette.FOREST if claimed else Palette.INK_SOFT, false, 700))
	row.add_child(texts)
	return tile


func _actions() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var freeze := RoundButton.new("snow", Tones.SKY, 112, "Freeze", "Streak freezes")
	freeze.badge = App.daily.freezes()
	freeze.pressed.connect(_show_freeze)
	row.add_child(freeze)
	var solved := App.daily.is_solved(App.daily.today())
	var play := CandyButton.new("SOLVED TODAY" if solved else "PLAY TODAY", Tones.FOREST, "check" if solved else "play", 116)
	play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	play.disabled = solved or not App.daily.has_puzzles()
	play.pressed.connect(func() -> void: App.play({"daily": true}))
	if not play.disabled:
		play.ready.connect(play.attract, CONNECT_ONE_SHOT)
	row.add_child(play)
	return row


func _show_freeze() -> void:
	var card := Card.panel(Card.cream(34))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	card.add_child(column)
	column.add_child(Ribbon.new("Streak freeze", Tones.SKY, 92, Fonts.TITLE - 6))
	var text := "A freeze covers one missed day, so your streak keeps glowing. You can hold %d. You have %d." % [DailyPuzzles.MAX_FREEZES, App.daily.freezes()]
	var label := UiTheme.label(text, Fonts.BODY, Palette.INK, false, 600)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	var buy := CandyButton.new("Buy for %d" % App.economy.streak_freeze_cost, Tones.SKY, "acorn", 104)
	buy.disabled = not App.daily.can_buy_freeze()
	buy.pressed.connect(func() -> void:
		if App.daily.buy_freeze():
			UiFeedback.reward()
			_sheet.dismiss()
			App.router.reload())
	column.add_child(buy)
	if not App.daily.can_buy_freeze():
		var why := "You already hold the most freezes." if App.daily.freezes() >= DailyPuzzles.MAX_FREEZES else "Not enough acorns yet."
		var note := UiTheme.label(why, Fonts.SMALL, Palette.INK_SOFT, false, 700)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(note)
	var close := CandyButton.new("Close", Tones.PEACH, "", 92)
	close.pressed.connect(func() -> void: _sheet.dismiss())
	column.add_child(close)
	_sheet = Sheet.new(card)
	_sheet.closed.connect(func() -> void: _sheet = null)
	add_child(_sheet)
