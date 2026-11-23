extends Control
## The Market (Figma "Village Store", spec §8): featured bundles, lamp packs,
## the acorn shelf (streak freeze) and decoration packs, plus Restore
## purchases. Real-money items go through the Billing port; while the store
## isn't connected, a tap says so plainly and nothing is charged.

var _frame: HubFrame
var _sheet: Sheet


func _ready() -> void:
	var frame := HubFrame.new("Market", App.MARKET)
	_frame = frame
	add_child(frame)
	frame.body.add_child(_keeper())
	var products := App.products()
	for product in products:
		if product.section == "featured":
			var card := ProductCard.new(product, "lamp" if product.id == "supporter_bundle" else "leaf", Tones.HONEY)
			card.buy.connect(_buy.bind(product))
			frame.body.add_child(card)
	frame.body.add_child(SectionTitle.new("lamp", "Lantern Stash", "Instant hints", Palette.HONEY_DARK))
	var lamps := HBoxContainer.new()
	lamps.add_theme_constant_override("separation", 14)
	for product in products:
		if product.section == "lamps":
			var card := ProductCard.new(product, "lamp", Tones.FOREST if product.badge != "" else Tones.PEACH, true)
			card.buy.connect(_buy.bind(product))
			lamps.add_child(card)
	frame.body.add_child(lamps)
	frame.body.add_child(SectionTitle.new("acorn", "Acorn Shelf", "Earned in play", Palette.WOOD))
	frame.body.add_child(_freeze_row())
	frame.body.add_child(SectionTitle.new("home", "Village Dioramas", "Cosmetic", Palette.FOREST))
	for product in products:
		if product.section == "decor":
			var card := ProductCard.new(product, "home", Tones.PEACH)
			card.buy.connect(_buy.bind(product))
			frame.body.add_child(card)
	frame.body.add_child(_footer())
	frame.rise_in()


func go_back() -> void:
	if _frame.close_sheet():
		return
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.dismiss()
	else:
		App.router.go(App.VILLAGE)


func _keeper() -> PanelContainer:
	var card := Card.panel(Card.cream(24))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	card.add_child(row)
	var owl := Barnaby.new(112)
	row.add_child(owl)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 4)
	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 10)
	title_row.add_child(UiTheme.label("Moss Market", Fonts.HEADING, Palette.INK, true, 700))
	var open := App.billing.is_available()
	title_row.add_child(Chip.new("Open" if open else "Closed", "", Palette.LEAF.lightened(0.6) if open else Palette.CARD_PEACH, Palette.FOREST if open else Palette.ACCENT, Fonts.TINY - 1))
	texts.add_child(title_row)
	var quote := UiTheme.label("\"Hand-carved treasures for cozy wanderers.\"", Fonts.SMALL, Palette.INK_SOFT, false, 600)
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(quote)
	row.add_child(texts)
	return card


func _freeze_row() -> PanelContainer:
	var card := Card.panel(Card.cream(22))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	card.add_child(row)
	var disc := RoundButton.new("snow", Tones.SKY, 100, "", "")
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.focus_mode = Control.FOCUS_NONE
	row.add_child(disc)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 2)
	texts.add_child(UiTheme.label("Streak Freeze", Fonts.BODY + 2, Palette.INK, true, 700))
	var note := UiTheme.label("Covers one missed daily. Held: %d / %d" % [App.daily.freezes(), DailyPuzzles.MAX_FREEZES], Fonts.TINY, Palette.INK_SOFT, false, 600)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(note)
	row.add_child(texts)
	var buy := CandyButton.new(str(App.economy.streak_freeze_cost), Tones.PEACH, "acorn", 84)
	buy.font_size = Fonts.BODY
	buy.custom_minimum_size.x = 180
	buy.accessibility_name = "Buy a streak freeze for %d acorns" % App.economy.streak_freeze_cost
	buy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	buy.disabled = not App.daily.can_buy_freeze()
	buy.pressed.connect(func() -> void:
		if App.daily.buy_freeze():
			UiFeedback.reward()
			App.router.reload())
	row.add_child(buy)
	return card


func _footer() -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	var restore := CandyButton.new("Restore purchases", Tones.WHITE, "restart", 88)
	restore.font_size = Fonts.BODY
	restore.pressed.connect(_restore)
	column.add_child(restore)
	var note := UiTheme.label("Handcrafted with warmth in Mosswick. Prices are set by the Play Store.", Fonts.TINY, Palette.INK_FAINT, false, 700)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	return column


func _buy(product: ProductInfo) -> void:
	if not App.billing.is_available():
		_closed_notice()
		return
	App.billing.purchase(product.id)


func _restore() -> void:
	if not App.billing.is_available():
		_closed_notice()
		return
	App.billing.restore()


func _closed_notice() -> void:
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
	ok.pressed.connect(func() -> void: _sheet.dismiss())
	column.add_child(ok)
	_sheet = Sheet.new(card)
	_sheet.closed.connect(func() -> void: _sheet = null)
	add_child(_sheet)
