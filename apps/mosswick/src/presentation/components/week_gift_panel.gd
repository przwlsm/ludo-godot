class_name WeekGiftPanel
extends PanelContainer
## The 7-day gift calendar: seven day tiles (collected ones ticked, today's
## outlined), Collect, then the gift and an offer to double it with an ad.
## Data in; taps go out as signals.

signal collect_pressed
signal double_pressed
signal done

var _tiles: Array[PanelContainer] = []
var _gifts: Array
var _actions: VBoxContainer
var _result: Label
var _double: CandyButton


## `gifts`: [{"kind", "amount"}] per day; `step`: today's day (0..6).
func _init(gifts: Array, step: int) -> void:
	_gifts = gifts
	add_theme_stylebox_override("panel", Card.cream(34))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	add_child(column)
	column.add_child(Ribbon.new("Daily gift", Tones.HONEY, 92, Fonts.TITLE - 6))
	var lead := UiTheme.label("A gift for every day you visit. Missed a day? Nothing is lost.", Fonts.SMALL, Palette.INK_SOFT, false, 700)
	lead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lead.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(lead)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_child(grid)
	for i in gifts.size():
		var tile := _tile(i, gifts[i], i < step, i == step)
		grid.add_child(tile)
		_tiles.append(tile)
	_actions = VBoxContainer.new()
	_actions.add_theme_constant_override("separation", 12)
	column.add_child(_actions)
	_result = UiTheme.label("", Fonts.HEADING - 4, Palette.FOREST, true, 700)
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result.accessibility_live = AccessibilityServer.LIVE_POLITE
	_result.hide()
	_actions.add_child(_result)
	var collect := CandyButton.new("Collect", Tones.LEAF, "check", 100)
	collect.pressed.connect(func() -> void:
		collect.hide()
		collect_pressed.emit())
	_actions.add_child(collect)


## The gift was paid: tick today's tile, say what came, offer the ad.
func show_collected(gift: Dictionary, can_double: bool) -> void:
	var day := int(gift.get("day", 1)) - 1
	if day >= 0 and day < _tiles.size():
		_mark_done(_tiles[day])
	_result.text = NextGoals._amount_text(gift.get("kind", ""), int(gift.get("amount", 0))) + "!"
	_result.show()
	UiFeedback.reward()
	if can_double:
		_double = CandyButton.new("Watch ad: double it", Tones.HONEY, "play", 88)
		_double.font_size = Fonts.BODY
		_double.pressed.connect(func() -> void:
			_double.disabled = true
			double_pressed.emit())
		_actions.add_child(_double)
	var ok := CandyButton.new("Lovely!", Tones.PEACH, "check", 88)
	ok.font_size = Fonts.BODY
	ok.pressed.connect(func() -> void: done.emit())
	_actions.add_child(ok)


func show_doubled(gift: Dictionary, extra: int) -> void:
	if _double != null:
		_double.hide()
	_result.text = NextGoals._amount_text(gift.get("kind", ""), int(gift.get("amount", 0)) + extra) + " (doubled!)"
	UiFeedback.reward()


func ad_failed() -> void:
	if _double != null:
		_double.disabled = false


func _tile(index: int, gift: Dictionary, collected: bool, today: bool) -> PanelContainer:
	var style := Card.warm(12)
	if today:
		style = style.duplicate() as StyleBoxFlat
		style.border_color = Palette.HONEY
		style.set_border_width_all(4)
	var tile := Card.panel(style)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 4)
	tile.add_child(stack)
	var last := index == _gifts.size() - 1
	var day := UiTheme.label("DAY %d" % (index + 1), Fonts.TINY, Palette.ACCENT, false, 800)
	day.add_theme_font_override("font", Fonts.caps(800, 2))
	day.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(day)
	var icon := IconView.new("chest" if last else ("lamp" if gift.kind == "lamps" else "acorn"), Palette.HONEY_DARK if gift.kind == "lamps" or last else Palette.WOOD, 46)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	stack.add_child(icon)
	var amount := UiTheme.label("+%d" % gift.amount, Fonts.SMALL, Palette.INK, true, 700)
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stack.add_child(amount)
	tile.accessibility_name = "Day %d: %s%s" % [index + 1, NextGoals._amount_text(gift.kind, gift.amount), ", collected" if collected else (", today" if today else "")]
	if collected:
		_mark_done(tile)
	return tile


func _mark_done(tile: PanelContainer) -> void:
	tile.modulate = Color(1, 1, 1, 0.55)
	var stack: VBoxContainer = tile.get_child(0)
	if stack.get_child_count() > 1 and stack.get_child(1) is IconView:
		(stack.get_child(1) as IconView).icon_name = "check"
		(stack.get_child(1) as IconView).set_color(Palette.FOREST)
