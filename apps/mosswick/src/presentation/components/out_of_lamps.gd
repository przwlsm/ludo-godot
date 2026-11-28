class_name OutOfLamps
extends PanelContainer
## The lamp sheet (Figma "Out of Hints"): Barnaby, how many lamps are left,
## the free lamp each day you play, inviting friends, and the way to the
## Market. No timers.

signal market_pressed
signal friends_pressed
signal done


func _init(lamps: int) -> void:
	add_theme_stylebox_override("panel", Card.cream(34))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	add_child(column)
	column.add_child(Ribbon.new("Out of lamps" if lamps == 0 else "Hint lamps", Tones.WOOD if lamps == 0 else Tones.HONEY, 92, Fonts.TITLE - 6))
	var owl := Barnaby.new(170)
	owl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(owl)
	ready.connect(owl.talk, CONNECT_ONE_SHOT)
	var text := "Barnaby searched high and low, but the lantern shelf is bare." if lamps == 0 else "You have %d lamp%s. Each hint uses one." % [lamps, "" if lamps == 1 else "s"]
	var label := UiTheme.label(text, Fonts.BODY, Palette.INK, false, 600)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	var daily := Card.panel(Card.warm(18))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	daily.add_child(row)
	row.add_child(IconView.new("lamp", Palette.HONEY_DARK, 48))
	var daily_text := UiTheme.label("A fresh lamp waits each new day you play.", Fonts.SMALL, Palette.INK_SOFT, false, 700)
	daily_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	daily_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(daily_text)
	column.add_child(daily)
	var invite := CandyButton.new("Invite friends: +%d lamps each" % App.invites.rules().inviter_lamps, Tones.SKY, "friends", 92)
	invite.font_size = Fonts.BODY
	invite.pressed.connect(func() -> void: friends_pressed.emit())
	column.add_child(invite)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	var ok := CandyButton.new("OK", Tones.PEACH, "check", 100)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.pressed.connect(func() -> void: done.emit())
	buttons.add_child(ok)
	var market := CandyButton.new("Lamp packs", Tones.HONEY, "lamp", 100)
	market.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	market.pressed.connect(func() -> void: market_pressed.emit())
	buttons.add_child(market)
