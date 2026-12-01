extends Control
## A district's level map, in the district's style:
## - "sky" (Figma "Observatory Hill"): the painting melting into a night sky,
##   the chapter plate with Atlas and Bonus, a dotted trail up to the
##   chapter's summit (a Mosscap dozing by the next level), and the next
##   puzzle's card;
## - "road" (Figma "Lantern Garden"): the painting behind the whole screen, a
##   wooden chapter plate with Star Chest and Rewards tabs, and a winding road
##   up to the chapter's chest (a Mosscap waiting by the next level).
## Both end in one big PLAY that stays put. A district that isn't open shows
## its trail locked and says what opens it. Layout and taps only.

const BAND_NAMES := ["", "Easy", "Medium", "Hard", "Expert"]
const HERO := 680.0
const ROAD_HERO := 430.0
const ROAD_TINT := Color(0.05, 0.03, 0.12)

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
	var road := _info.map_style == "road"
	var painting := RoundedPicture.load_texture(_info.art)
	if road:
		add_child(Backdrop.new(painting, [[0.0, Color(ROAD_TINT, 0.1)], [0.6, Color(ROAD_TINT, 0.22)], [1.0, Color(ROAD_TINT, 0.5)]]))
	var frame := HubFrame.new("District Map", "", true, "District")
	_frame = frame
	frame.bleed()
	if road:
		frame.band_header(Palette.PAGE)
	frame.header.hide_acorns()
	frame.header.back_pressed.connect(go_back)
	frame.header.lamps_pressed.connect(func() -> void: App.router.go(App.MARKET))
	add_child(frame)
	var stage: MapStage
	if road:
		stage = MapStage.new(null, Color(0, 0, 0, 0), Color(0, 0, 0, 0), ROAD_HERO)
		stage.hero.add_child(_road_hero())
	else:
		stage = MapStage.new(painting, _info.sky_top, _info.sky_bottom, HERO, _info.focus)
		stage.hero.add_child(_hero())
	var trail := _trail(road)
	stage.add_child(trail)
	frame.body.add_child(stage)
	if not road or not _open:
		frame.body.add_child(_gutter(_card(), 28))
	frame.add_footer(_footer())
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


## Over the painting: the district's name, the chapter plate, and the Atlas
## and Bonus buttons down the right side.
func _hero() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	var place := UiTheme.label(_info.name.to_upper(), Fonts.BODY, Color("#4B3C3A", 0.85), true, 700)
	place.add_theme_font_override("font", Fonts.caps(800, 6))
	place.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(place)
	column.add_child(_chapter_banner())
	if not _open:
		var chip := Chip.new(_why_locked(), "lock", Color(Palette.CARD, 0.94), Palette.WOOD_DARK, Fonts.SMALL)
		var gap := MarginContainer.new()
		gap.add_theme_constant_override("margin_top", 18)
		gap.add_child(chip)
		column.add_child(gap)
	var side := VBoxContainer.new()
	side.size_flags_horizontal = Control.SIZE_SHRINK_END
	side.add_theme_constant_override("separation", 14)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 26)
	side.add_child(spacer)
	var atlas := _side_button("map", "Atlas", "Atlas: the techniques book")
	atlas.pressed.connect(func() -> void: App.router.go(App.JOURNAL))
	side.add_child(atlas)
	var bonus := _side_button("chest", "Bonus", "Bonus: today's puzzle")
	bonus.badge = 1 if App.daily.has_puzzles() and not App.daily.is_solved(App.daily.today()) else 0
	bonus.pressed.connect(func() -> void: App.router.go(App.DAILY))
	side.add_child(bonus)
	column.add_child(side)
	return column


## Over the painting, road style: the wooden chapter plate, and the Star
## Chest and Rewards tabs hanging under it.
func _road_hero() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	var solved := 0
	var stars := 0
	for level: int in _levels():
		if _open and App.progress.is_solved(_pool, level):
			solved += 1
		if _open:
			stars += App.progress.stars(_pool, level)
	var plate := WoodBanner.new(_chapter_title(), solved, _levels().size(), "+%d acorns" % App.economy.chapter_complete, _chapter > 0, _can_go_next())
	plate.previous.connect(_show_chapter.bind(_chapter - 1))
	plate.next.connect(_show_chapter.bind(_chapter + 1))
	column.add_child(plate)
	var tabs := HBoxContainer.new()
	var chest := WoodTab.new("star", "Star Chest", "%d/%d" % [stars, _levels().size() * 3])
	chest.pressed.connect(func() -> void: App.router.go(App.JOURNAL))
	tabs.add_child(chest)
	if not _open:
		var chip := Chip.new(_why_locked(), "lock", Color(Palette.CARD, 0.94), Palette.WOOD_DARK, Fonts.TINY)
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL | Control.SIZE_SHRINK_CENTER
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tabs.add_child(chip)
	else:
		var gap := Control.new()
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.add_child(gap)
	var daily_waiting := App.daily.has_puzzles() and not App.daily.is_solved(App.daily.today())
	var rewards := WoodTab.new("chest", "Rewards", "Claim 1" if daily_waiting else "Daily", Palette.TERRACOTTA)
	rewards.pressed.connect(func() -> void: App.router.go(App.DAILY))
	tabs.add_child(rewards)
	column.add_child(tabs)
	return column


func _side_button(icon: String, caption: String, spoken: String) -> RoundButton:
	var button := RoundButton.new(icon, Tones.WHITE, 96, "", spoken)
	button.icon_scale = 0.62
	button.custom_minimum_size = Vector2(108, 108)
	button.add_child(_caption_inside(caption))
	return button


## The word inside a side button, under its icon (as in Figma).
func _caption_inside(text: String) -> Label:
	var label := UiTheme.label(text, Fonts.TINY - 4, Palette.INK, false, 800)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.anchor_right = 1.0
	label.offset_top = 58
	label.offset_bottom = 84
	return label


func _chapter_title() -> String:
	var name := _info.chapter_name(_chapter) if _open else ""
	return "Chapter %d · %s" % [_chapter + 1, name] if name != "" else "Chapter %d" % (_chapter + 1)


func _can_go_next() -> bool:
	return _chapter < _chapters() - 1 and _chapter_reached(_chapter + 1)


func _chapter_banner() -> ChapterBanner:
	var title := _chapter_title()
	var stars := 0
	for level: int in _levels():
		if _open:
			stars += App.progress.stars(_pool, level)
	var banner := ChapterBanner.new(title, stars, _levels().size() * 3, _chapter > 0, _can_go_next())
	banner.previous.connect(_show_chapter.bind(_chapter - 1))
	banner.next.connect(_show_chapter.bind(_chapter + 1))
	return banner


## A chapter opens once the level before it is solved.
func _chapter_reached(chapter: int) -> bool:
	var first := chapter * Campaign.CHAPTER
	return first == 0 or App.progress.is_solved(_pool, first - 1)


func _trail(road: bool) -> LevelPath:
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
	var trail: LevelPath = RoadPath.new(nodes) if road else LevelPath.new(nodes)
	trail.summit_name = _info.summit
	var pieces := App.piece_set()
	if _open and pieces != null:
		trail.companion = [pieces.body, pieces.face("hi" if road else "sleepy"), pieces.accessory(App.outfit_for(_info.id))]
		trail.companion_name = "Sleeper Moss"
	var levels := _levels()
	trail.node_pressed.connect(func(index: int) -> void: _play(levels[index]))
	return trail


## The level PLAY opens: the next one in this chapter, else its first.
func _target() -> int:
	var current := _campaign.current_level()
	return current if _in_chapter() else _levels()[0]


func _in_chapter() -> bool:
	var current := _campaign.current_level()
	return _levels().has(current) and not App.progress.is_solved(_pool, current)


func _card() -> Control:
	if not _open:
		return _locked_card()
	var target := _target()
	var puzzle := _campaign.puzzle(target)
	var reward := 0
	var facts := []
	if puzzle != null:
		var band := clampi(puzzle.band, 0, 4)
		reward = App.economy.solve_reward(band, false) if not App.progress.is_solved(_pool, target) else 0
		var par := App.economy.par_seconds(puzzle.size, band, puzzle.k)
		facts.append(["timer", "Par time", "%d:%02d" % [par / 60, par % 60]])
		facts.append(["grid", "Board", "%d×%d · %s" % [puzzle.size, puzzle.size, BAND_NAMES[band]]])
	var kicker := "Next puzzle" if _in_chapter() else "Play again"
	return NextLevelCard.new(kicker, "Level %d" % (target + 1), reward, facts, _info.chapter_line(_chapter))


## Why the district is closed, and what opens it.
func _locked_card() -> Control:
	var card := Card.panel(Card.cream(28))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	card.add_child(column)
	var heading := UiTheme.label(_why_locked(), Fonts.BODY + 2, Palette.INK, true, 700)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(heading)
	var note := UiTheme.label(_info.tagline, Fonts.SMALL, Palette.INK_SOFT, false, 600)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	return card


func _why_locked() -> String:
	var opener := App.restoration.opener_of(_info.id)
	if opener != null and not App.restoration.is_restored(opener.id):
		return "Restore %s to open" % opener.name
	return "Opening in a coming update"


## The big button under the scrolling map.
func _footer() -> Control:
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_top", 30)
	if not _open:
		var opener := App.restoration.opener_of(_info.id)
		if opener == null or App.restoration.is_restored(opener.id):
			return pad
		var go := PlayButton.new("VILLAGE", "GO TO THE", "", Tones.WOOD, "home")
		go.pressed.connect(func() -> void: App.router.go(App.VILLAGE))
		pad.add_child(go)
		return pad
	var target := _target()
	var play := PlayButton.new("PLAY" if _in_chapter() else "REPLAY", "READY?" if _in_chapter() else "AGAIN?", "Lv. %d" % (target + 1))
	play.pressed.connect(_play.bind(target))
	play.ready.connect(play.attract, CONNECT_ONE_SHOT)
	pad.add_child(play)
	return pad


func _gutter(part: Control, top := 0) -> MarginContainer:
	var pad := MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, int(Palette.GUTTER))
	pad.add_theme_constant_override("margin_top", top)
	pad.add_child(part)
	return pad


## Opens with the next level in view.
func _scroll_to_current(trail: LevelPath) -> void:
	var index := trail.current_index()
	if index < 0:
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(trail):
		return
	var y := trail.global_position.y - _frame.body.global_position.y + trail.node_center(index).y
	_frame.scroll.scroll_vertical = int(maxf(0.0, y - _frame.scroll.size.y * 0.5))


func _show_chapter(chapter: int) -> void:
	App.router.go(App.DISTRICT, {"district": _info.id, "chapter": chapter})


func _play(level: int) -> void:
	if _open:
		App.play({"level": level, "pool": _pool})
