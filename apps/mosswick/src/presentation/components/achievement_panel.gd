class_name AchievementPanel
extends PanelContainer
## "Achievement unlocked!": the milestones just reached, and the outfit one
## of them brings. Shown by HubFrame on the next hub screen.

signal done
## The player wants to try on the new outfit (opens the Journal).
signal outfit_pressed


func _init(entries: Array) -> void:
	add_theme_stylebox_override("panel", Card.cream(34))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	add_child(column)
	column.add_child(Ribbon.new("Achievement!" if entries.size() == 1 else "Achievements!", Tones.FOREST, 92, Fonts.TITLE - 6))
	var outfit := ""
	for entry: Dictionary in entries:
		column.add_child(_row(entry))
		if entry.outfit != "" and outfit == "":
			outfit = entry.outfit
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	var ok := CandyButton.new("Lovely!", Tones.LEAF, "check", 100)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.pressed.connect(func() -> void: done.emit())
	buttons.add_child(ok)
	if outfit != "":
		var wear := CandyButton.new("Try it on", Tones.HONEY, "star", 100)
		wear.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wear.pressed.connect(func() -> void: outfit_pressed.emit())
		buttons.add_child(wear)
	ready.connect(UiFeedback.reward, CONNECT_ONE_SHOT)


func _row(entry: Dictionary) -> PanelContainer:
	var card := Card.panel(Card.warm(18))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	if entry.outfit != "":
		var portrait := PieceView.new(App.piece_set(), entry.outfit)
		portrait.custom_minimum_size = Vector2(96, 96)
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(portrait)
	else:
		row.add_child(IconView.new("star", Palette.HONEY_DARK, 64))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	texts.add_child(UiTheme.label(entry.name, Fonts.BODY + 2, Palette.INK, true, 700))
	var detail := UiTheme.label(entry.detail + (" New outfit: %s!" % Outfits.name_of(entry.outfit) if entry.outfit != "" else ""), Fonts.SMALL, Palette.INK_SOFT, false, 600)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(detail)
	row.add_child(texts)
	return card
