extends Control
## The Trophy Cabinet (Figma badge collection): your overall progress, the
## two badges you are closest to, category tabs and tier pills, every badge
## as a card (the crown relic as a long one), and a note from the village
## workshop. A tap on a badge opens it up close. Layout and taps only.

const CATEGORIES := ["", "streaks", "puzzles", "mastery", "village", "seasons"]
const CATEGORY_NAMES := ["All", "Streak", "Solve", "Skill", "Village", "Season"]
const TIERS := ["", "bronze", "silver", "gold", "celestial"]

var _frame: HubFrame
var _grid: VBoxContainer
var _category := 0
var _tier := 0
var _sheet: Sheet
## Where Back goes (the screen that opened the cabinet).
var _back_to := App.JOURNAL


func setup(params: Dictionary) -> void:
	var back: Variant = params.get("back", "")
	if back is String and App.SCREENS.has(back) and back != App.TROPHIES:
		_back_to = back


func _ready() -> void:
	_frame = HubFrame.new("Trophy Cabinet", "", true, "Collection")
	_frame.header.hide_acorns()
	_frame.header.back_pressed.connect(go_back)
	_frame.header.lamps_pressed.connect(func() -> void: App.router.go(App.MARKET))
	add_child(_frame)
	var body := _frame.body
	body.add_child(TrophySummary.new())
	var closest := App.achievements.closest(2)
	if not closest.is_empty():
		body.add_child(SectionTitle.new("star", "Almost there", "Spotlight", Palette.HONEY_DARK))
		var duo := HBoxContainer.new()
		duo.add_theme_constant_override("separation", 20)
		for entry in closest:
			var card := _card(entry)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			duo.add_child(card)
		body.add_child(duo)
	body.add_child(SectionTitle.new("trophy", "All badges", "%d / %d" % [App.achievements.unlocked_count(), App.achievements.list().size()], Palette.WOOD))
	var tabs := SegmentedTabs.new(PackedStringArray(CATEGORY_NAMES), 60)
	tabs.changed.connect(func(index: int) -> void:
		_category = index
		_fill())
	body.add_child(tabs)
	var dots := [Color(0, 0, 0, 0)]
	for tier: String in TIERS.slice(1):
		dots.append(BadgeMedallion.TIERS[tier][1])
	var pills := FilterPills.new(PackedStringArray(["All", "Bronze", "Silver", "Gold", "Celestial"]), dots)
	pills.changed.connect(func(index: int) -> void:
		_tier = index
		_fill())
	body.add_child(pills)
	_grid = VBoxContainer.new()
	_grid.add_theme_constant_override("separation", 20)
	body.add_child(_grid)
	_fill()
	body.add_child(_workshop_note())
	_frame.rise_in()


func go_back() -> void:
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.dismiss()
	elif not _frame.close_sheet():
		App.router.go(_back_to)


## The badges that pass the tab and the pill: two to a row, a wide one on
## its own row.
func _fill() -> void:
	for child in _grid.get_children():
		child.queue_free()
	var row: HBoxContainer = null
	var shown := 0
	for entry in App.achievements.list():
		if _category > 0 and entry.category != CATEGORIES[_category]:
			continue
		if _tier > 0 and entry.tier != TIERS[_tier]:
			continue
		shown += 1
		var card := _card(entry)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if entry.wide:
			_pad(row)
			_grid.add_child(card)
			row = null
			continue
		if row == null or row.get_child_count() >= 2:
			row = HBoxContainer.new()
			row.add_theme_constant_override("separation", 20)
			_grid.add_child(row)
		row.add_child(card)
	_pad(row)
	if shown == 0:
		var none := UiTheme.label("No badges here yet.", Fonts.BODY, Palette.INK_SOFT, false, 700)
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_grid.add_child(none)


## A row left with one card keeps it at half width.
func _pad(row: HBoxContainer) -> void:
	if row != null and row.get_child_count() == 1:
		var filler := Control.new()
		filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(filler)


func _card(entry: Dictionary) -> BadgeCard:
	var earned := App.achievements.is_unlocked(entry.id)
	var when := BadgeDetail.TrophyDates.words(App.achievements.unlocked_at(entry.id)) if earned else ""
	var card := BadgeCard.new(entry, App.achievements.progress_of(entry), earned, when, entry.wide)
	card.pressed.connect(_open.bind(entry))
	return card


func _open(entry: Dictionary) -> void:
	if _sheet != null and is_instance_valid(_sheet):
		return
	var detail := BadgeDetail.new(entry)
	_sheet = Sheet.new(detail)
	detail.done.connect(_sheet.dismiss)
	add_child(_sheet)


## The cozy note at the bottom: more badges are on their way.
func _workshop_note() -> PanelContainer:
	var card := Card.panel(Card.warm(22))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	card.add_child(row)
	row.add_child(BadgeMedallion.new("bronze", "book", true, 88))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 2)
	texts.add_child(UiTheme.label("From the village workshop", Fonts.BODY, Palette.INK, true, 700))
	var note := UiTheme.label("New badges are being crafted. Keep solving, and check back after each season.", Fonts.TINY, Palette.INK_SOFT, false, 600)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(note)
	row.add_child(texts)
	return card
