class_name SolvedPanel
extends VBoxContainer
## The result (Figma "Level Complete", spec §10): a wooden "SOLVED!" plank
## unfurls, "PERFECT!" slams on for a perfect solve, the acorns count up in a
## wood-framed card, then Next breathes to invite a tap. Home leaves;
## Challenge sends a friend this level with your time. A screen may add what
## comes next (`add_extra`) and offer an ad that doubles the acorns.

signal next_pressed
signal home_pressed
signal share_pressed
signal double_pressed

var _acorns: CounterPill
var _report: SolveReport
var _note: Label
var _reward: Control
var _share: Control
var _body: VBoxContainer
var _double: CandyButton


## `next_label` is the main button's text ("NEXT LEVEL", "CALENDAR"), or ""
## when there is nothing next.
func _init(report: SolveReport, perfect: bool, title: String, subtitle: String, next_label: String) -> void:
	_report = report
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 0)
	var top := Control.new()
	top.custom_minimum_size = Vector2(0, 120)
	add_child(top)
	var ribbon := Ribbon.new("SOLVED!", Tones.WOOD, 116, Fonts.HUGE)
	ribbon.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	ribbon.offset_left = -290
	ribbon.offset_right = 290
	ribbon.offset_bottom = 116
	top.add_child(ribbon)
	var stamp: Stamp = null
	if perfect:
		stamp = Stamp.new("PERFECT!", Palette.BERRY, 9.0)
		stamp.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		stamp.offset_top = 70
		stamp.offset_left = -stamp.custom_minimum_size.x - 6
		stamp.offset_right = -6
		stamp.z_index = 3
		top.add_child(stamp)
	var frame := Card.panel(Card.wood_frame(26))
	add_child(frame)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	frame.add_child(body)
	_body = body
	body.add_child(_heading(title, subtitle))
	var stars: StarRow = null
	if report.stars > 0:
		stars = StarRow.new(report.stars, mini(report.stars_before, report.stars))
		stars.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		body.add_child(stars)
		body.add_child(_star_notes(report))
	_reward = _reward_tile(report, perfect)
	body.add_child(_reward)
	_note = UiTheme.label(_note_text(report, perfect), Fonts.SMALL, Palette.INK_SOFT, false, 600)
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
	var share := RoundButton.new("share", Tones.SKY, 104, "", "Challenge a friend")
	share.pressed.connect(func() -> void: share_pressed.emit())
	buttons.add_child(share)
	_share = share
	var next := CandyButton.new(next_label if next_label != "" else "ALL DONE", Tones.FOREST, "play", 104)
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next.disabled = next_label == ""
	next.pressed.connect(func() -> void: next_pressed.emit())
	buttons.add_child(next)
	ready.connect(func() -> void:
		ribbon.unfurl(0.1)
		if stars != null:
			stars.reveal(0.35)
		if stamp != null:
			stamp.slam(0.55)
		_count_up()
		if not next.disabled:
			next.attract())


func _heading(title: String, subtitle: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var disc := RoundButton.new("sprout", Tones.PEACH, 84, "", "")
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.focus_mode = Control.FOCUS_NONE
	row.add_child(disc)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	texts.add_child(UiTheme.label(title, Fonts.HEADING, Palette.INK, true, 700))
	texts.add_child(UiTheme.label(subtitle, Fonts.TINY, Palette.ACCENT, false, 800))
	row.add_child(texts)
	return row


func _reward_tile(report: SolveReport, perfect: bool) -> PanelContainer:
	var tile := Card.panel(Card.warm(20))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	tile.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	var caption := UiTheme.label("ACORNS", Fonts.TINY, Palette.ACCENT, false, 800)
	caption.add_theme_font_override("font", Fonts.caps(800, 3))
	texts.add_child(caption)
	var extra := []
	if perfect and report.first_time:
		extra.append("perfect bonus")
	if report.chapter_bonus > 0:
		extra.append("+%d %s" % [report.chapter_bonus, report.bonus_name.to_lower()])
	if report.star_bonus > 0:
		extra.append("+%d for new stars" % report.star_bonus)
	if report.perk_bonus > 0:
		extra.append("+%d %s" % [report.perk_bonus, report.perk_name.to_lower() if report.perk_name != "" else "village perks"])
	texts.add_child(UiTheme.label(", ".join(extra) if not extra.is_empty() else "for the village", Fonts.TINY, Palette.FOREST, false, 700))
	row.add_child(texts)
	_acorns = CounterPill.new("acorn", Palette.WOOD, 0, false)
	_acorns.custom_minimum_size = Vector2(230, 84)
	_acorns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_acorns)
	return tile


func _count_up() -> void:
	var tween := create_tween()
	tween.tween_interval(0.8)
	tween.tween_callback(func() -> void:
		_acorns.set_value(_report.total())
		if _report.total() > 0:
			UiFeedback.reward())


## Adds a part (what comes next) above the note.
func add_extra(part: Control) -> void:
	_body.add_child(part)
	_body.move_child(part, _note.get_index())


## Offers a rewarded ad that pays this solve's acorns again.
func offer_double() -> void:
	_double = CandyButton.new("Watch ad: double acorns", Tones.HONEY, "play", 80)
	_double.font_size = Fonts.SMALL + 2
	_double.pressed.connect(func() -> void:
		_double.disabled = true
		double_pressed.emit())
	_body.add_child(_double)
	_body.move_child(_double, _reward.get_index() + 1)


## The ad paid: count up to the doubled amount.
func show_doubled(extra: int) -> void:
	if _double != null:
		_double.hide()
	if extra > 0:
		_acorns.set_value(_report.total() + extra)
		UiFeedback.reward()
		say("Doubled! +%d more acorns." % extra)


## The ad didn't play to the end: the offer stays.
func double_failed() -> void:
	if _double != null:
		_double.disabled = false
	say("The ad didn't finish, so nothing was added. Try again any time.")


## For a puzzle a friend can't be challenged to (a Weekend Garden shape).
func hide_share() -> void:
	_share.hide()


## For a solve that pays nothing and can't be shared (a Zen puzzle).
func calm() -> void:
	_reward.hide()
	_share.hide()


## Replaces the note under the reward (e.g. "Copied!").
func say(text: String) -> void:
	if text != "":
		_note.text = text


## What each star asks, ticked off: solved, no hints or slips, the time.
func _star_notes(report: SolveReport) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	var timed := report.seconds > 0 and report.seconds <= report.par
	var perfect := report.stars - (1 if timed else 0) >= 2
	for entry: Array in [[true, "Solved"], [perfect, "No hints"], [timed, "Under %s" % Challenge.time_text(report.par)]]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 4)
		line.add_child(IconView.new("check" if entry[0] else "close", Palette.FOREST if entry[0] else Palette.INK_FAINT, 26))
		line.add_child(UiTheme.label(entry[1], Fonts.TINY, Palette.INK if entry[0] else Palette.INK_FAINT, false, 700))
		row.add_child(line)
	return row


func _note_text(report: SolveReport, perfect: bool) -> String:
	if report.new_best:
		return "New best time! %s, down from %s." % [Challenge.time_text(report.seconds), Challenge.time_text(report.best_before)]
	if not report.first_time:
		if report.star_bonus > 0:
			return "New stars! Each one pays %d acorns the first time." % (report.star_bonus / maxi(1, report.stars - report.stars_before))
		if report.stars > 0 and report.stars < 3:
			return "Solved again. Beat the time with no hints for every star."
		return "Solved again. Acorns are paid on the first solve."
	if report.stars > 0 and report.stars < 3:
		return "Replay any time for the stars you missed."
	if perfect:
		return "No hints, no slips. Barnaby is impressed!"
	return "Acorns restore the village."
