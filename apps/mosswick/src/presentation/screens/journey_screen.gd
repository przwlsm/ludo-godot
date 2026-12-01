extends Control
## Journeys: when every level of every area is solved, the celebration (the
## journey counted, its acorns, a new finisher badge with confetti), the
## badge shelf, and Start the next journey (the areas start over, boards
## turned and mirrored; the village, perks and badges stay). Before that, it
## shows the badges and how far this journey has come. Layout and taps only:
## App.journeys does the work.

var _frame: HubFrame
var _start: CandyButton
var _confirm := false


func _ready() -> void:
	_frame = HubFrame.new("Journeys", "", true)
	_frame.header.back_pressed.connect(go_back)
	_frame.header.lamps_pressed.connect(func() -> void: App.router.go(App.MARKET))
	add_child(_frame)
	var journeys := App.journeys
	var earned: Array = []
	var finished_now := journeys.can_finish()
	if finished_now:
		earned = journeys.finish()
	var done := journeys.finished_count()
	var title := "Mosswick complete!" if finished_now or (journeys.all_solved() and journeys.can_start_next()) else "Your journeys"
	var ribbon := Ribbon.new(title, Tones.HONEY, 96, Fonts.TITLE - 6)
	_frame.body.add_child(ribbon)
	ribbon.ready.connect(ribbon.unfurl.bind(0.15), CONNECT_ONE_SHOT)
	_frame.body.add_child(_hero(finished_now, earned, done))
	_frame.body.add_child(SectionTitle.new("star", "Finisher badges", "%d / %d" % [_earned(), Journeys.BADGES.size()], Palette.HONEY_DARK))
	_frame.body.add_child(BadgeShelf.new())
	if journeys.can_start_next():
		_frame.body.add_child(_next_journey())
	var back := CandyButton.new("Back to the village", Tones.WHITE, "home", 88)
	back.font_size = Fonts.BODY
	back.pressed.connect(func() -> void: App.router.go(App.VILLAGE))
	_frame.body.add_child(back)
	_frame.rise_in()
	if finished_now:
		UiFeedback.win()
		if not UiFeedback.reduced_motion():
			var confetti := Confetti.new(get_viewport_rect().size.x)
			add_child(confetti)


func go_back() -> void:
	if _frame.close_sheet():
		return
	App.router.go(App.VILLAGE)


## The big medal: the badge just earned, the latest one, or the next to win.
func _hero(finished_now: bool, earned: Array, done: int) -> PanelContainer:
	var card := Card.panel(Card.cream(28))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)
	var shown: Array = earned if not earned.is_empty() else _latest_badge()
	var has_one := not shown.is_empty()
	if not has_one:
		shown = App.journeys.next_badge() if not App.journeys.next_badge().is_empty() else Journeys.BADGES[0]
	var medal := Medal.new(shown[1], shown[0], has_one, 220)
	medal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(medal)
	if has_one and not UiFeedback.reduced_motion():
		medal.ready.connect(func() -> void: Motion.pop(medal, 1.15), CONNECT_ONE_SHOT)
	var lines: Array[String] = []
	if finished_now:
		lines.append("Journey %d finished: every level of every area solved!" % done)
		lines.append("+%d acorns" % App.economy.journey_acorns)
		if not earned.is_empty():
			lines.append("New badge: %s" % earned[2])
	elif App.journeys.all_solved():
		lines.append("Journey %d finished. Ready for the next one?" % done)
	else:
		lines.append("Journey %d: %d of %d levels solved." % [App.journeys.lap(), _solved(), _levels()])
		lines.append("Solve every level of every area to finish it and earn %s." % shown[2])
	for i in lines.size():
		var label := UiTheme.label(lines[i], Fonts.HEADING - 6 if i == 0 else Fonts.BODY - 2, Palette.INK if i == 0 else Palette.INK_SOFT, i == 0, 700)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(label)
	card.accessibility_name = " ".join(lines)
	return card


## Start the next journey, with what it means; a second tap to be sure.
func _next_journey() -> PanelContainer:
	var card := Card.panel(Card.cream(24))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)
	var next := App.journeys.lap() + 1
	column.add_child(UiTheme.label("Journey %d" % next, Fonts.HEADING - 4, Palette.INK, true, 700))
	var what := UiTheme.label("Every area starts again from level 1, with the boards turned and mirrored so they feel new. Your village, perks, outfits and badges all stay.", Fonts.SMALL, Palette.INK_SOFT, false, 600)
	what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(what)
	_start = CandyButton.new("Start Journey %d" % next, Tones.FOREST, "play", 100)
	_start.pressed.connect(_on_start)
	column.add_child(_start)
	return card


func _on_start() -> void:
	if not _confirm:
		_confirm = true
		_start.set_label("Tap again to start")
		return
	if App.journeys.start_next():
		UiFeedback.reward()
		App.router.go(App.VILLAGE)


func _latest_badge() -> Array:
	var latest: Array = []
	for badge: Array in Journeys.BADGES:
		if App.journeys.has_badge(badge[1]):
			latest = badge
	return latest


func _earned() -> int:
	var n := 0
	for badge: Array in Journeys.BADGES:
		if App.journeys.has_badge(badge[1]):
			n += 1
	return n


func _solved() -> int:
	var n := 0
	for pool: String in App.journey_pools():
		n += App.progress.solved_count(pool)
	return n


func _levels() -> int:
	var n := 0
	for pool: String in App.journey_pools():
		n += App.campaign_for(pool).level_count()
	return n
