class_name RestoreSheet
extends PanelContainer
## The building sheet (Figma "Restore Building"): the building overgrown and
## restored side by side, its story, the three style choices and the acorn
## cost with Restore. After restoring, styles can be bought and worn.

signal done

const ROOF_COLOURS := [Color("#7B9A4A"), Color("#C7643C"), Color("#8A6A4A")]

var _building: Building
var _after: CottageArt
var _styles: VBoxContainer


func _init(building: Building) -> void:
	_building = building
	add_theme_stylebox_override("panel", Card.cream(30))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	add_child(column)
	column.add_child(_head())
	column.add_child(_before_after())
	var story := UiTheme.label(building.story, Fonts.SMALL + 1, Palette.INK, false, 600)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var story_box := Card.panel(Card.warm(20))
	story_box.add_child(story)
	column.add_child(story_box)
	var restored := App.restoration.is_restored(building.id)
	var owned := 0
	for style: Array in building.styles:
		if App.restoration.owns_style(building.id, style[0]):
			owned += 1
	column.add_child(SectionTitle.new("home", "Styles", "%d of %d owned" % [owned, building.styles.size()], Palette.WOOD))
	_styles = VBoxContainer.new()
	_styles.add_theme_constant_override("separation", 10)
	column.add_child(_styles)
	_fill_styles()
	if not restored:
		column.add_child(_restore_row())


func _head() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var disc := RoundButton.new("home", Tones.HONEY, 88, "", "")
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.focus_mode = Control.FOCUS_NONE
	row.add_child(disc)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	var name_label := UiTheme.label(_building.name, Fonts.HEADING + 2, Palette.INK, true, 700)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(name_label)
	titles.add_child(UiTheme.label(_building.plot, Fonts.TINY, Palette.ACCENT, false, 800))
	row.add_child(titles)
	var close := RoundButton.new("close", Tones.CREAM, 76, "", "Close")
	close.pressed.connect(func() -> void: done.emit())
	row.add_child(close)
	return row


func _before_after() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var restored := App.restoration.is_restored(_building.id)
	var style_index := maxi(0, _building.style_index(App.restoration.chosen_style(_building.id)))
	row.add_child(_panel("Overgrown", CottageArt.new(ROOF_COLOURS[0], 1.0), Palette.INK_SOFT))
	_after = CottageArt.new(ROOF_COLOURS[style_index % ROOF_COLOURS.size()], 0.0)
	row.add_child(_panel("Restored" if restored else "After", _after, Palette.FOREST))
	return row


func _panel(caption: String, art: CottageArt, color: Color) -> PanelContainer:
	var box := Card.panel(Card.warm(14))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	box.add_child(column)
	art.custom_minimum_size = Vector2(0, 190)
	column.add_child(art)
	var label := UiTheme.label(caption, Fonts.TINY, color, false, 800)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(label)
	return box


func _fill_styles() -> void:
	for child in _styles.get_children():
		child.queue_free()
	var restored := App.restoration.is_restored(_building.id)
	for i in _building.styles.size():
		var style: Array = _building.styles[i]
		var owned := App.restoration.owns_style(_building.id, style[0])
		var chosen: bool = restored and App.restoration.chosen_style(_building.id) == style[0]
		var label: String = style[1] if owned else "%s · %d" % [style[1], style[2]]
		if chosen:
			label += " · worn"
		var tone := Tones.FOREST if chosen else (Tones.PEACH if owned else Tones.WHITE)
		var button := CandyButton.new(label, tone, "check" if chosen else ("" if owned else "acorn"), 80)
		button.font_size = Fonts.SMALL
		button.disabled = not restored or (not owned and App.wallet.acorns < style[2])
		button.accessibility_description = "Worn" if chosen else ("Owned" if owned else "%d acorns" % style[2])
		button.pressed.connect(_choose.bind(i))
		_styles.add_child(button)


func _choose(index: int) -> void:
	var style: Array = _building.styles[index]
	var bought := not App.restoration.owns_style(_building.id, style[0])
	if App.restoration.choose_style(_building.id, style[0]):
		_after.roof = ROOF_COLOURS[index % ROOF_COLOURS.size()]
		_after.queue_redraw()
		if bought:
			UiFeedback.reward()
		if not UiFeedback.reduced_motion():
			Motion.pop(_after, 1.08)
		_fill_styles()


func _restore_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var cost := CounterPill.new("acorn", Palette.WOOD, _building.cost, false)
	cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost.custom_minimum_size = Vector2(200, 92)
	cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cost)
	var can := App.restoration.can_restore(_building.id)
	var is_next := App.restoration.next_building() == _building
	var text := "Restore" if can else ("Need %d more" % (_building.cost - App.wallet.acorns) if is_next else "Restore earlier ones first")
	var restore := CandyButton.new(text, Tones.FOREST, "home" if can else "", 104)
	restore.font_size = Fonts.BODY if can else Fonts.SMALL
	restore.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	restore.disabled = not can
	restore.pressed.connect(_restore)
	if can:
		restore.ready.connect(restore.attract, CONNECT_ONE_SHOT)
	row.add_child(restore)
	return row


func _restore() -> void:
	if not App.restoration.restore(_building.id):
		return
	UiFeedback.win()
	done.emit()
