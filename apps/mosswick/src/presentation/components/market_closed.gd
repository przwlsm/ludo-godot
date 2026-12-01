class_name MarketClosed
## The notice shown when the Play Store isn't connected yet (a debug build,
## or before release): nothing can be bought and nothing is charged.


## Opens the notice over `parent` as a sheet and returns it.
static func show(parent: Node) -> Sheet:
	var card := Card.panel(Card.cream(34))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	card.add_child(column)
	column.add_child(Ribbon.new("Market closed", Tones.WOOD, 92, Fonts.TITLE - 6))
	var text := "Pip is still stocking the shelves. Purchases open with the Play Store release; nothing has been charged."
	var label := UiTheme.label(text, Fonts.BODY, Palette.INK, false, 600)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	var ok := CandyButton.new("OK", Tones.FOREST, "check", 96)
	column.add_child(ok)
	var sheet := Sheet.new(card)
	ok.pressed.connect(sheet.dismiss)
	parent.add_child(sheet)
	return sheet
