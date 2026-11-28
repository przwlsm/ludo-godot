extends Control
## A district's level map (Figma "Observatory Hill / Lantern Garden"): the
## district painting, a chapter card with progress, the trail of ten levels
## and one PLAY. A district that isn't open shows its trail locked and says
## what opens it. Layout and taps only.

const BAND_NAMES := ["", "Easy", "Medium", "Hard", "Expert"]

var _info: DistrictInfo
var _campaign: Campaign
var _pool := ""
var _chapter := 0
var _open := false
var _frame: HubFrame


func setup(params: Dictionary) -> void:
	var id: Variant = params.get("district", App.VILLAGE)
	_info = App.find_district(id) if id is String else null
	if _info == null and not App.districts().is_empty():
		_info = App.districts()[0]
	_pool = _info.pool if _info != null else ""
	_campaign = App.campaign_for(_pool)
	_open = App.is_district_open(_info)
	var wanted: Variant = params.get("chapter", -1)
	var last := maxi(0, _chapters() - 1)
	_chapter = clampi(wanted, 0, last) if wanted is int and wanted >= 0 else mini(_chapter_of(_campaign.current_level()), last)


func _ready() -> void:
	if _info == null:
		App.router.go(App.VILLAGE)
		return
	add_child(Backdrop.new(RoundedPicture.load_texture(_info.art), [
		[0.0, Color(Palette.PAGE, 0.96)],
		[0.16, Color(Palette.PAGE, 0.55)],
		[0.5, Color(Palette.PAGE, 0.0)],
		[0.82, Color(Palette.PAGE, 0.35)],
		[1.0, Color(Palette.PAGE, 0.96)],
	]))
	var frame := HubFrame.new("Map", "", true)
	_frame = frame
	frame.header.back_pressed.connect(go_back)
	frame.header.lamps_pressed.connect(func() -> void: App.router.go(App.MARKET))
	add_child(frame)
	frame.body.add_child(_chapter_card())
	if not _open:
		frame.body.add_child(_footer())  # why it's locked, before the trail
	var trail := _trail()
	frame.body.add_child(trail)
	if _open:
		frame.body.add_child(_footer())
	frame.rise_in()
	_scroll_to_current(trail)


func go_back() -> void:
	if _frame == null or not _frame.close_sheet():
		App.router.go(App.VILLAGE)


func _chapters() -> int:
	if not _open:
		return 1
	return ceili(float(_campaign.level_count()) / Campaign.CHAPTER)


func _chapter_of(level: int) -> int:
	return level / Campaign.CHAPTER


func _levels() -> Array:
	var first := _chapter * Campaign.CHAPTER
	var last := mini(first + Campaign.CHAPTER, _campaign.level_count()) if _open else first + Campaign.CHAPTER
	return range(first, last)


func _chapter_card() -> PanelContainer:
	var card := Card.panel(Card.cream(26))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	card.add_child(column)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	column.add_child(row)
	var prev := RoundButton.new("back", Tones.CREAM, 68, "", "Previous chapter")
	prev.disabled = _chapter <= 0
	prev.pressed.connect(_show_chapter.bind(_chapter - 1))
	row.add_child(prev)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	var place := UiTheme.label(_info.name.to_upper(), Fonts.TINY, Palette.ACCENT, false, 800)
	place.add_theme_font_override("font", Fonts.caps(800, 3))
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titles.add_child(place)
	var heading := UiTheme.label("Chapter %d" % (_chapter + 1), Fonts.TITLE, Palette.INK, true, 700)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titles.add_child(heading)
	row.add_child(titles)
	var next := RoundButton.new("arrow", Tones.CREAM, 68, "", "Next chapter")
	next.disabled = _chapter >= _chapters() - 1 or not _chapter_reached(_chapter + 1)
	next.pressed.connect(_show_chapter.bind(_chapter + 1))
	row.add_child(next)
	var solved := 0
	var perfect := 0
	for level: int in _levels():
		if _open and App.progress.is_solved(_pool, level):
			solved += 1
		if _open and App.progress.is_perfect(_pool, level):
			perfect += 1
	var stats := HBoxContainer.new()
	var left := UiTheme.label("%d / %d solved" % [solved, _levels().size()], Fonts.TINY, Palette.INK_SOFT, false, 800)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(left)
	stats.add_child(UiTheme.label("%d perfect" % perfect, Fonts.TINY, Palette.FOREST, false, 800))
	column.add_child(stats)
	column.add_child(Meter.new(float(solved) / maxf(1.0, _levels().size()), Palette.HONEY, Palette.CARD_LINE, 16))
	return card


## A chapter opens once the level before it is solved.
func _chapter_reached(chapter: int) -> bool:
	var first := chapter * Campaign.CHAPTER
	return first == 0 or App.progress.is_solved(_pool, first - 1)


func _trail() -> LevelPath:
	var current := _campaign.current_level()
	var nodes := []
	for level: int in _levels():
		var state := LevelPath.LOCKED
		if _open:
			if App.progress.is_perfect(_pool, level):
				state = LevelPath.PERFECT
			elif App.progress.is_solved(_pool, level):
				state = LevelPath.DONE
			elif level == current:
				state = LevelPath.CURRENT
		nodes.append([level + 1, state, App.progress.stars(_pool, level) if _open else 0])
	var trail := LevelPath.new(nodes)
	var levels := _levels()
	trail.node_pressed.connect(func(index: int) -> void: _play(levels[index]))
	return trail


func _footer() -> Control:
	if not _open:
		var card := Card.panel(Card.cream(28))
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 8)
		card.add_child(column)
		var opener := App.restoration.opener_of(_info.id)
		var title := "Restore %s to open" % opener.name if opener != null and not App.restoration.is_restored(opener.id) else "Opening in a coming update"
		var heading := UiTheme.label(title, Fonts.BODY + 2, Palette.INK, true, 700)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(heading)
		var note := UiTheme.label(_info.tagline, Fonts.SMALL, Palette.INK_SOFT, false, 600)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(note)
		if opener != null and not App.restoration.is_restored(opener.id):
			var go := CandyButton.new("Go to the village", Tones.LEAF, "home", 84)
			go.font_size = Fonts.BODY
			go.pressed.connect(func() -> void: App.router.go(App.VILLAGE))
			column.add_child(go)
		return card
	var current := _campaign.current_level()
	var in_chapter := _levels().has(current) and not App.progress.is_solved(_pool, current)
	var target: int = current if in_chapter else _levels()[0]
	var puzzle := _campaign.puzzle(target)
	var play := CandyButton.new("PLAY  %d" % (target + 1) if in_chapter else "REPLAY  %d" % (target + 1), Tones.LEAF, "play", 116)
	play.font_size = Fonts.TITLE
	play.pressed.connect(_play.bind(target))
	play.ready.connect(play.attract, CONNECT_ONE_SHOT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.add_child(play)
	if puzzle != null:
		var chip := Chip.new("%d×%d · %s" % [puzzle.size, puzzle.size, BAND_NAMES[clampi(puzzle.band, 0, 4)]], "sprout", Palette.CARD, Palette.ACCENT, Fonts.TINY + 1, true)
		column.add_child(chip)
	return column


## Opens with the next level in view (the trail starts at the bottom).
func _scroll_to_current(trail: LevelPath) -> void:
	var index := trail.current_index()
	if index < 0:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(trail):
		return
	var y := trail.position.y + trail.node_center(index).y
	_frame.scroll.scroll_vertical = int(maxf(0.0, y - _frame.scroll.size.y * 0.45))


func _show_chapter(chapter: int) -> void:
	App.router.go(App.DISTRICT, {"district": _info.id, "chapter": chapter})


func _play(level: int) -> void:
	if _open:
		App.play({"level": level, "pool": _pool})
