class_name GiftPanel
extends PanelContainer
## "Lamps from friends": the invite rewards that just arrived, one line each,
## and the total. Shown by HubFrame when Invites hands lamps over.

signal done


func _init(gifts: Array) -> void:
	add_theme_stylebox_override("panel", Card.cream(34))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	add_child(column)
	column.add_child(Ribbon.new("Lamps from friends", Tones.HONEY, 92, Fonts.TITLE - 6))
	var total := 0
	for gift: Dictionary in gifts:
		total += int(gift.amount)
		var row := Card.panel(Card.warm(18))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		row.add_child(line)
		line.add_child(IconView.new("friends" if gift.reason == Invites.FRIEND_JOINED else "lamp", Palette.HONEY_DARK, 48))
		var text := UiTheme.label(_line(gift), Fonts.SMALL, Palette.INK, false, 700)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_child(text)
		line.add_child(UiTheme.label("+%d" % gift.amount, Fonts.BODY, Palette.FOREST, true, 700))
		column.add_child(row)
	var sum := UiTheme.label("%d hint lamps added." % total, Fonts.BODY, Palette.INK_SOFT, false, 700)
	sum.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sum)
	var ok := CandyButton.new("Thank you!", Tones.LEAF, "check", 100)
	ok.pressed.connect(func() -> void: done.emit())
	column.add_child(ok)
	ready.connect(UiFeedback.reward, CONNECT_ONE_SHOT)


static func _line(gift: Dictionary) -> String:
	var friend: String = gift.friend if gift.friend != "" else "A friend"
	if gift.reason == Invites.FRIEND_JOINED:
		return "%s joined with your code and solved their first levels." % friend
	return "Welcome gift from %s's invite." % friend if gift.friend != "" else "Your welcome gift for joining with a friend's code."
