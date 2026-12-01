class_name RestoreSheet
extends PanelContainer
## The building sheet (Figma "Restore Building"): the building overgrown and
## restored side by side, its story, what restoring it gives (its gift, its
## lasting perk, the district it opens), the three style choices, and how
## much moss is cleared: its chapter's puzzles solved, with Play for the next
## one. After restoring, styles can be bought and worn.

signal done

const ROOF_COLOURS := [Color("#7B9A4A"), Color("#C7643C"), Color("#8A6A4A")]

var _building: Building
var _after: CottageArt
var _styles: VBoxContainer


func _init(building: Building) -> void:
	_building = building
	var glass := Card.glass(30)
	glass.bg_color = Palette.GLASS  # solid: the cream page mustn't show through
	add_theme_stylebox_override("panel", glass)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	add_child(column)
	column.add_child(_head())
	column.add_child(_before_after())
	var story := UiTheme.label(building.story, Fonts.SMALL + 1, Palette.NIGHT_INK, false, 600)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var story_box := Card.panel(Card.glass_inset(20))
	story_box.add_child(story)
	column.add_child(story_box)
	var restored := App.restoration.is_restored(building.id)
	var gets_title := SectionTitle.new("star", "Your perk" if restored else "What you get", "Yours" if restored else "When restored", Palette.GOLD_TRIM)
	gets_title.use_night()
	column.add_child(gets_title)
	var gets := PerkList.new()
	gets.add_perk(building)
	if not restored:
		gets.add_gift(building)
	if building.opens != "":
		var info := App.district_of_pool(building.opens)
		var district_name: String = info.name if info != null else building.opens.capitalize()
		gets.add_row("map", "Opens %s" % district_name, "A new district with its own puzzles.", Palette.SKY)
	column.add_child(gets)
	var owned := 0
	for style: Array in building.styles:
		if App.restoration.owns_style(building.id, style[0]):
			owned += 1
	var styles_title := SectionTitle.new("home", "Styles", "%d of %d owned" % [owned, building.styles.size()], Palette.GOLD_TRIM)
	styles_title.use_night()
	column.add_child(styles_title)
	_styles = VBoxContainer.new()
	_styles.add_theme_constant_override("separation", 10)
	column.add_child(_styles)
	_fill_styles()
	if not restored:
		column.add_child(_progress())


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
	var name_label := UiTheme.label(_building.name, Fonts.HEADING + 2, Palette.NIGHT_INK, true, 700)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(name_label)
	titles.add_child(UiTheme.label(_building.plot, Fonts.TINY, Palette.GOLD_TRIM, false, 800))
	row.add_child(titles)
	var close := RoundButton.new("close", Tones.GLASS, 76, "", "Close")
	close.pressed.connect(func() -> void: done.emit())
	row.add_child(close)
	return row


func _before_after() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var restored := App.restoration.is_restored(_building.id)
	var style_index := maxi(0, _building.style_index(App.restoration.chosen_style(_building.id)))
	row.add_child(_panel("Now" if not restored else "Before", CottageArt.new(ROOF_COLOURS[0], App.restoration.moss_of(_building.id) if not restored else 1.0), Palette.NIGHT_SOFT))
	_after = CottageArt.new(ROOF_COLOURS[style_index % ROOF_COLOURS.size()], 0.0)
	row.add_child(_panel("Restored" if restored else "After", _after, Palette.LEAF.lightened(0.25)))
	return row


func _panel(caption: String, art: CottageArt, color: Color) -> PanelContainer:
	var box := Card.panel(Card.glass_inset(14))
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
	if not restored:
		_style_preview()
		return
	for i in _building.styles.size():
		var style: Array = _building.styles[i]
		var owned := App.restoration.owns_style(_building.id, style[0])
		var chosen: bool = restored and App.restoration.chosen_style(_building.id) == style[0]
		var label: String = style[1] if owned else "%s · %d" % [style[1], style[2]]
		if chosen:
			label += " · worn"
		var tone := Tones.FOREST if chosen else Tones.GLASS
		var button := CandyButton.new(label, tone, "check" if chosen else ("" if owned else "acorn"), 80)
		button.font_size = Fonts.SMALL
		button.disabled = not restored or (not owned and App.wallet.acorns < style[2])
		button.accessibility_description = "Worn" if chosen else ("Owned" if owned else "%d acorns" % style[2])
		button.pressed.connect(_choose.bind(i))
		_styles.add_child(button)


## Not restored yet: the styles to look forward to, plainly not buttons.
func _style_preview() -> void:
	var note := UiTheme.label("Restore it first, then choose a style:", Fonts.SMALL, Palette.NIGHT_SOFT, false, 700)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_styles.add_child(note)
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 10)
	flow.add_theme_constant_override("v_separation", 10)
	_styles.add_child(flow)
	for style: Array in _building.styles:
		var owned := App.restoration.owns_style(_building.id, style[0])
		var text: String = "%s · included" % style[1] if owned else "%s · %d" % [style[1], style[2]]
		flow.add_child(Chip.new(text, "check" if owned else "acorn", Color(1, 1, 1, 0.07), Palette.GOLD_TRIM, Fonts.TINY + 1))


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


## How much moss is cleared, and Play for the next puzzle of its chapter
## (or which building comes first).
func _progress() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var solved := App.restoration.solved_of(_building.id)
	var needed := Restoration.PUZZLES_EACH
	var is_next := App.restoration.next_building() == _building
	if not is_next:
		var before := App.restoration.next_building()
		var wait := UiTheme.label("Restore %s first: its puzzles come before these." % (before.name if before != null else "the others"), Fonts.SMALL, Palette.NIGHT_SOFT, false, 700)
		wait.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(wait)
		return box
	var line := UiTheme.label("Clearing the moss: %d / %d puzzles" % [solved, needed], Fonts.SMALL, Palette.NIGHT_INK, false, 700)
	box.add_child(line)
	box.add_child(Meter.new(float(solved) / needed, Palette.LEAF, Color(1, 1, 1, 0.1), 14))
	var left := needed - solved
	var play := CandyButton.new("Play level %d · %d more to go" % [App.campaign.current_level() + 1, left], Tones.FOREST, "play", 100)
	play.font_size = Fonts.BODY - 2
	play.pressed.connect(func() -> void:
		done.emit()
		App.router.go(App.PUZZLE, {"pool": App.POOL}))
	play.ready.connect(play.attract, CONNECT_ONE_SHOT)
	box.add_child(play)
	return box
