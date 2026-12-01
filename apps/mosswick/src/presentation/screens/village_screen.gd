extends Control
## The Village home (Figma "Village Home", spec §10): the header with the
## wallet, the village scene with one big PLAY, the daily status, the buildings
## to restore, the districts row and the bottom navigation. Layout and taps only.

const BAND_NAMES := ["", "Easy", "Medium", "Hard", "Expert"]

var _frame: HubFrame
var _sheet: Sheet
var _gift: CandyButton


func _ready() -> void:
	var frame := HubFrame.new("Village", App.VILLAGE)
	_frame = frame
	frame.header.lamps_pressed.connect(func() -> void: App.router.go(App.MARKET))
	add_child(frame)
	var hero := VillageHero.new(App.VILLAGE_ART, _level_text(), VillageLife.new(App.restoration.restored_count(), App.outfit_for("village")))
	hero.play_pressed.connect(func() -> void:
		if App.journeys.all_solved():
			App.router.go(App.JOURNEY)  # every level done: the celebration and the next journey
		else:
			App.play())
	frame.body.add_child(hero)
	hero.add_child(_daily_badge())
	if App.week_gifts.ready():
		_gift = _gift_badge()
		hero.add_child(_gift)
		App.week_gifts.changed.connect(_on_gift_collected)
	if App.weekend.active():
		frame.body.add_child(WeekendCard.new())
	frame.body.add_child(_invite_banner())
	frame.body.add_child(_restore_section())
	frame.body.add_child(_districts_section())
	var zen := CandyButton.new("Zen Garden · endless calm puzzles", Tones.LEAF, "sprout", 88)
	zen.font_size = Fonts.BODY
	zen.pressed.connect(func() -> void: App.router.go(App.ZEN))
	frame.body.add_child(zen)
	frame.rise_in()
	# A solve restored a building: celebrate it here, one at a time.
	if not App.restored_waiting.is_empty():
		_show_reward.call_deferred(App.restored_waiting.pop_front())


func go_back() -> void:
	if _frame.close_sheet():
		return
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.dismiss()
	else:
		get_tree().quit()


## Under PLAY: the level it opens. Once the Village is done, PLAY moves on
## to the next area, and its name leads the line.
func _level_text() -> String:
	if App.journeys.all_solved():
		return "All of Mosswick complete! See your badge"
	var pool := App.main_pool()
	var area := App.campaign_for(pool)
	var level := area.current_level()
	var puzzle := area.puzzle(level)
	var prefix := "Journey %d · " % App.journeys.lap() if App.journeys.lap() > 1 else ""
	if pool != App.POOL:
		var info := App.district_of_pool(pool)
		prefix += "%s · " % info.name if info != null else ""
	if puzzle == null:
		return "%sLevel %d" % [prefix, level + 1]
	return "%sLevel %d • %d×%d %s" % [prefix, level + 1, puzzle.size, puzzle.size, BAND_NAMES[clampi(puzzle.band, 0, 4)]]


## Today's daily, on the scene's top-left corner: a tap opens the calendar.
func _daily_badge() -> CandyButton:
	var solved := App.daily.is_solved(App.daily.today())
	var streak := App.daily.streak()
	var text := "Daily done" if solved else "Daily ready"
	if streak > 1:
		text += " · %d days" % streak
	var badge := CandyButton.new(text, Tones.WHITE, "calendar", 76)
	badge.font_size = Fonts.TINY + 1
	var width := Fonts.display(700).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, badge.font_size).x + 120
	badge.custom_minimum_size.x = width
	badge.size = badge.custom_minimum_size
	badge.position = Vector2(24, 24)
	badge.pressed.connect(func() -> void: App.router.go(App.DAILY))
	return badge


## Today's gift, when it waits uncollected: under the daily badge.
func _gift_badge() -> CandyButton:
	var badge := CandyButton.new("Gift ready", Tones.HONEY, "chest", 76)
	badge.font_size = Fonts.TINY + 1
	badge.custom_minimum_size.x = Fonts.display(700).get_string_size("Gift ready", HORIZONTAL_ALIGNMENT_LEFT, -1, badge.font_size).x + 120
	badge.size = badge.custom_minimum_size
	badge.position = Vector2(24, 112)
	badge.pressed.connect(func() -> void: _frame.open_week_gift())
	return badge


func _on_gift_collected() -> void:
	if _gift != null and is_instance_valid(_gift):
		_gift.hide()


func _exit_tree() -> void:
	if App.week_gifts.changed.is_connected(_on_gift_collected):
		App.week_gifts.changed.disconnect(_on_gift_collected)


## Invite friends for lamps: a slim card under the scene.
func _invite_banner() -> CandyButton:
	var lamps: int = App.invites.rules().inviter_lamps
	var banner := CandyButton.new("Invite friends · +%d lamps each" % lamps, Tones.HONEY, "friends", 88)
	banner.font_size = Fonts.BODY
	banner.pressed.connect(func() -> void: App.router.go(App.FRIENDS))
	return banner


## Restore the village, in night glass: progress, the building cards and
## the perks the restored buildings give.
func _restore_section() -> PanelContainer:
	var glass := Card.glass(22)
	glass.bg_color = Palette.GLASS
	var panel := Card.panel(glass)
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 16)
	panel.add_child(section)
	var buildings := App.restoration.buildings
	var restored := App.restoration.restored_count()
	var title := SectionTitle.new("home", "Restore the village", "%d / %d restored" % [restored, buildings.size()], Palette.GOLD_TRIM)
	title.use_night()
	section.add_child(title)
	section.add_child(Meter.new(float(restored) / maxi(1, buildings.size()), Palette.GOLD_TRIM, Color(1, 1, 1, 0.1), 10))
	var goal := App.restoration.goal()
	if not goal.is_empty():
		section.add_child(_now_restoring(goal))
	var strip := ScrollContainer.new()
	strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	TouchScroll.enable(strip)
	strip.custom_minimum_size = Vector2(0, BuildingCard.CARD_SIZE.y + 30)
	section.add_child(strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	strip.add_child(row)
	var next := App.restoration.next_building()
	for building in buildings:
		var card := BuildingCard.new(building, App.restoration.is_restored(building.id), building == next, App.restoration.solved_of(building.id))
		card.pressed.connect(_open_building.bind(building))
		row.add_child(card)
	section.add_child(_perks_section())
	return panel


## What the restored village does for the player, or how to start.
func _perks_section() -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 12)
	var earned := App.perks.earned()
	var title := App.perks.title()
	var title_row := SectionTitle.new("star", "Village perks", "%d earned" % earned.size(), Palette.GOLD_TRIM)
	title_row.use_night()
	section.add_child(title_row)
	var list := PerkList.new()
	if title != "":
		list.add_row("star", title, "Every building restored: your title shows by your name on friends' boards.", Palette.HONEY)
	for building in earned:
		list.add_perk(building)
	if earned.is_empty():
		var next := App.restoration.next_building()
		if next != null and next.perk != "":
			list.add_row(PerkList.ICONS.get(next.perk, "star"), "Clear the moss on %s to earn %s" % [next.name, next.perk_title], next.perk_text, Palette.NIGHT_SOFT)
	section.add_child(list)
	return section


## "Every puzzle clears the moss": the building being restored, its moss
## shrinking with each solve, how many puzzles are left, and Play.
func _now_restoring(goal: Dictionary) -> PanelContainer:
	var card := Card.panel(Card.glass_inset(18))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	var art := CottageArt.new(Color("#B5653D"), App.restoration.moss_of(goal.id))
	art.custom_minimum_size = Vector2(170, 150)
	row.add_child(art)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 8)
	row.add_child(column)
	column.add_child(UiTheme.label("NOW RESTORING", Fonts.TINY - 2, Palette.GOLD_TRIM, false, 800))
	var title := UiTheme.label(goal.name, Fonts.BODY, Palette.NIGHT_INK, true, 700)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(title)
	column.add_child(Meter.new(float(goal.solved) / goal.needed, Palette.LEAF, Color(1, 1, 1, 0.1), 12))
	var left: int = goal.needed - goal.solved
	column.add_child(UiTheme.label("%d / %d · %d more puzzle%s" % [goal.solved, goal.needed, left, "" if left == 1 else "s"], Fonts.TINY, Palette.NIGHT_SOFT, false, 700))
	var play := CandyButton.new("Play", Tones.FOREST, "play", 72)
	play.font_size = Fonts.SMALL
	play.pressed.connect(func() -> void: App.router.go(App.PUZZLE, {"pool": App.POOL}))
	column.add_child(play)
	card.accessibility_name = "Now restoring %s: %d of %d puzzles solved" % [goal.name, goal.solved, goal.needed]
	return card


func _open_building(building: Building) -> void:
	var sheet := RestoreSheet.new(building)
	sheet.done.connect(func() -> void: _sheet.dismiss())
	_sheet = Sheet.new(sheet)
	_sheet.closed.connect(func() -> void: _sheet = null)
	add_child(_sheet)


func _districts_section() -> VBoxContainer:
	var section := VBoxContainer.new()
	section.add_theme_constant_override("separation", 16)
	var infos := App.districts()
	var open := 0
	for info in infos:
		if App.is_district_open(info):
			open += 1
	section.add_child(SectionTitle.new("map", "Mosswick Districts", "%d / %d open" % [open, infos.size()]))
	var strip := ScrollContainer.new()
	strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	TouchScroll.enable(strip)
	strip.custom_minimum_size = Vector2(0, DistrictCard.CARD_SIZE.y + 30)
	section.add_child(strip)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	strip.add_child(row)
	for info in infos:
		var playable := App.is_district_open(info)
		var total := App.campaign_for(info.pool).level_count() if playable else 0
		var solved := App.progress.solved_count(info.pool) if playable else 0
		var opener := App.restoration.opener_of(info.id)
		var hint := "Restore %s" % opener.name if opener != null and not App.restoration.is_restored(opener.id) else ""
		var card := DistrictCard.new(info, mini(solved, total), total, hint)
		card.pressed.connect(func() -> void: App.router.go(App.DISTRICT, {"district": info.id}))
		row.add_child(card)
	return section


## Just restored: what it gave, what it does from now on, and (the last one)
## the whole village's gift and title. Closing it shows the village again.
func _show_reward(building: Building) -> void:
	var glass := Card.glass(30)
	glass.bg_color = Palette.GLASS
	var card := Card.panel(glass)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	card.add_child(column)
	var heading := UiTheme.label("Restored!", Fonts.TITLE - 4, Palette.GOLD_TRIM, true, 700)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(heading)
	var line := UiTheme.label(building.story, Fonts.SMALL, Palette.NIGHT_SOFT, false, 600)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(line)
	var list := PerkList.new()
	list.add_gift(building, "Your gift")
	list.add_perk(building)
	if App.restoration.is_complete():
		var whole := App.restoration.complete_gift
		list.add_row("star", "%s!" % whole.title, "Every building restored: +%d acorns and your title on friends' boards." % whole.acorns, Palette.HONEY)
	column.add_child(list)
	var ok := CandyButton.new("Lovely", Tones.HONEY, "check", 96)
	column.add_child(ok)
	UiFeedback.reward()
	_sheet = Sheet.new(card)
	ok.pressed.connect(_sheet.dismiss)
	_sheet.closed.connect(func() -> void:
		_sheet = null
		App.router.reload())
	add_child(_sheet)
