class_name HintCard
extends PanelContainer
## Barnaby's hint bubble (spec §4): nudge chip, one sentence of what is forced
## and why, then "Show me" applies it or "Got it" lets the player do it.
## Slides up with a bounce; the main sentence types itself out.

signal show_me
signal got_it

var _title: Label


func _init(hint: Hint, k: int, noun: String, plural: String) -> void:
	add_theme_stylebox_override("panel", Card.cream(28))
	mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	add_child(row)
	var owl := Barnaby.new(124)
	owl.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(owl)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 10)
	row.add_child(column)
	column.add_child(_chip(HintCopy.chip(hint)))
	_title = UiTheme.label(HintCopy.title(hint, k, noun, plural), Fonts.HEADING - 4, Palette.INK, true, 600)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.accessibility_live = AccessibilityServer.LIVE_ASSERTIVE
	column.add_child(_title)
	var detail_text := HintCopy.detail(hint, noun, plural)
	if detail_text != "":
		var detail := UiTheme.label(detail_text, Fonts.SMALL, Palette.INK_SOFT)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(detail)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	var show_button := CandyButton.new("Show me", Tones.FOREST, "star", 88)
	show_button.font_size = Fonts.BODY + 2
	show_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	show_button.pressed.connect(func() -> void: show_me.emit())
	buttons.add_child(show_button)
	var ok := CandyButton.new("Got it", Tones.PEACH, "check", 88)
	ok.font_size = Fonts.BODY + 2
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.pressed.connect(func() -> void: got_it.emit())
	buttons.add_child(ok)
	ready.connect(func() -> void:
		owl.talk()
		_type_out())


func _type_out() -> void:
	if UiFeedback.reduced_motion():
		return
	_title.visible_ratio = 0.0
	var seconds := clampf(_title.text.length() * 0.022, 0.35, 1.2)
	create_tween().tween_property(_title, "visible_ratio", 1.0, seconds).set_delay(0.25)


func _chip(text: String) -> PanelContainer:
	var box := StyleBoxFlat.new()
	box.bg_color = Palette.TERRACOTTA.lightened(0.45)
	box.set_corner_radius_all(26)
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	var chip := Card.panel(box)
	chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	chip.add_child(UiTheme.label(text, Fonts.SMALL, Palette.TERRACOTTA_DARK, true, 600))
	return chip
