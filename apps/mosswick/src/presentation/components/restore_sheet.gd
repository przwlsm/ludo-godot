class_name RestoreSheet
extends PanelContainer
## The building sheet (Figma "Restore Building"): the building overgrown and
## restored in one picture with a drag handle, its story, what restoring it gives (its gift, its
## lasting perk, the district it opens), the three style choices, and how
## much moss is cleared: its chapter's puzzles solved, with Play for the next
## one. After restoring, styles can be bought and worn.

signal done

var _building: Building
var _after: BuildingArt
var _scroll: ScrollContainer
var _body: VBoxContainer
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
	# The title and Play stay put; what is between scrolls on short screens.
	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	TouchScroll.enable(_scroll)
	column.add_child(_scroll)
	var outer := column
	column = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 20)
	column.minimum_size_changed.connect(_fit)
	_scroll.add_child(column)
	_body = column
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
		outer.add_child(_progress())


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


## As tall as its content, up to what the screen has room for.
func _fit() -> void:
	if is_inside_tree():
		_scroll.custom_minimum_size.y = minf(_body.get_combined_minimum_size().y, get_viewport_rect().size.y - 520.0)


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


## Overgrown and restored in one picture, with a handle to drag between them.
func _before_after() -> BeforeAfter:
	var restored := App.restoration.is_restored(_building.id)
	var style := maxi(0, _building.style_index(App.restoration.chosen_style(_building.id)))
	var before := BuildingArt.new(_building.id, 0, 0.0, 1.0 if restored else App.restoration.moss_of(_building.id))
	_after = BuildingArt.new(_building.id, style, 1.0, 0.0, true)
	before.framed = false
	_after.framed = false
	return BeforeAfter.new(before, _after, "Before" if restored else "Now", "Restored")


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
		_after.accent = BuildingArt.accent_of(_building.id, index)
		if bought:
			UiFeedback.reward()
		if not UiFeedback.reduced_motion():
			_after.stretch = 0.92
			create_tween().tween_property(_after, "stretch", 1.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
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
