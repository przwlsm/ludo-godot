class_name WeekendCard
extends PanelContainer
## The Weekend Garden on the Village screen (Saturdays and Sundays): this
## weekend's shape, how many of its three puzzles are solved, and Play,
## Collect bonus or "all done". Taps go through App.weekend.

var _column: VBoxContainer


func _init() -> void:
	add_theme_stylebox_override("panel", Card.cream(24))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	add_child(row)
	var shape := App.weekend.shape()
	if shape != null:
		var icon := MaskIcon.new(shape.mask, shape.size, Palette.FOREST, 120.0)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
	_column = VBoxContainer.new()
	_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_column.add_theme_constant_override("separation", 8)
	row.add_child(_column)
	_build()


func _build() -> void:
	for child in _column.get_children():
		child.queue_free()
	var shape := App.weekend.shape()
	var caption := UiTheme.label("WEEKEND GARDEN", Fonts.TINY, Palette.ACCENT, false, 800)
	caption.add_theme_font_override("font", Fonts.caps(800, 3))
	_column.add_child(caption)
	var solved := App.weekend.solved_count()
	_column.add_child(UiTheme.label("%s puzzles" % (shape.name if shape != null else "Shaped"), Fonts.HEADING - 4, Palette.INK, true, 700))
	var pips := PipRow.new(WeekendEvent.PER_WEEKEND, solved, Palette.FOREST, Palette.CARD_LINE, 30.0)
	pips.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_column.add_child(pips)
	var rules := App.economy
	if App.weekend.can_claim():
		var collect := CandyButton.new("Collect: +%d acorns, +%d lamps" % [rules.weekend_acorns, rules.weekend_lamps], Tones.HONEY, "chest", 80)
		collect.font_size = Fonts.SMALL + 2
		collect.pressed.connect(_claim)
		_column.add_child(collect)
	elif App.weekend.next_level() >= 0:
		_column.add_child(_note("Solve all %d for +%d acorns and +%d lamps." % [WeekendEvent.PER_WEEKEND, rules.weekend_acorns, rules.weekend_lamps]))
		var play := CandyButton.new("Play", Tones.LEAF, "play", 80)
		play.font_size = Fonts.BODY
		play.pressed.connect(func() -> void: App.router.go(App.PUZZLE, {"weekend": true, "level": App.weekend.next_level()}))
		_column.add_child(play)
	else:
		_column.add_child(_note("All done! A new shape arrives next weekend."))


func _claim() -> void:
	var paid := App.weekend.claim()
	if not paid.is_empty():
		UiFeedback.reward()
	_build()


func _note(text: String) -> Label:
	var label := UiTheme.label(text, Fonts.SMALL, Palette.INK_SOFT, false, 700)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
