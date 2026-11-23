class_name SolvedPanel
extends VBoxContainer
## The result (Figma "Level Complete", spec §10): a wooden "SOLVED!" plank
## unfurls, "PERFECT!" slams on for a perfect solve, the acorns count up in a
## wood-framed card, then Next breathes to invite a tap. Home leaves.

signal next_pressed
signal home_pressed

var _acorns: CounterPill
var _report: SolveReport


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
	body.add_child(_heading(title, subtitle))
	body.add_child(_reward_tile(report, perfect))
	var note := UiTheme.label(_note(report, perfect), Fonts.SMALL, Palette.INK_SOFT, false, 600)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(note)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	body.add_child(buttons)
	var home := RoundButton.new("home", Tones.CREAM, 104, "", "Home")
	home.pressed.connect(func() -> void: home_pressed.emit())
	buttons.add_child(home)
	var next := CandyButton.new(next_label if next_label != "" else "ALL DONE", Tones.FOREST, "play", 104)
	next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next.disabled = next_label == ""
	next.pressed.connect(func() -> void: next_pressed.emit())
	buttons.add_child(next)
	ready.connect(func() -> void:
		ribbon.unfurl(0.1)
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


func _note(report: SolveReport, perfect: bool) -> String:
	if not report.first_time:
		return "Solved again. Acorns are paid on the first solve."
	if perfect:
		return "No hints, no slips. Barnaby is impressed!"
	return "Acorns restore the village."
