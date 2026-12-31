extends Control
## The Journal (Figma "Mossling Journal", spec §10 Collection): your puzzle
## record, the piece companions (equip one) and their outfits, achievements,
## Barnaby's book of techniques, the board themes, and each district's
## collection with how to open it. Cosmetic only.

const COLLECTIONS := [
	["observatory", "star", "Sky Atlas", "Each finished chapter draws a constellation."],
	["lantern_garden", "lamp", "Lantern Shelf", "Collect paper, glass and festival lanterns."],
]

var _swatches: Array[ThemeSwatch] = []
var _frame: HubFrame
var _sheet: Sheet


func _ready() -> void:
	var frame := HubFrame.new("Journal", App.JOURNAL)
	_frame = frame
	frame.header.lamps_pressed.connect(func() -> void: App.router.go(App.MARKET))
	add_child(frame)
	var ribbon := Ribbon.new("VILLAGE JOURNAL", Tones.WOOD, 96, Fonts.HEADING)
	frame.body.add_child(ribbon)
	ribbon.ready.connect(ribbon.unfurl.bind(0.15), CONNECT_ONE_SHOT)
	frame.body.add_child(_record())
	frame.body.add_child(SectionTitle.new("star", "Finisher badges", "Journey %d" % App.journeys.lap(), Palette.HONEY_DARK))
	var shelf := BadgeShelf.new(true)
	shelf.open.connect(func() -> void: App.router.go(App.JOURNEY))
	frame.body.add_child(shelf)
	frame.body.add_child(SectionTitle.new("sprout", "Companions", ("%d families" if App.piece_sets().size() != 1 else "%d family") % App.piece_sets().size()))
	for pieces: PieceSet in App.piece_sets():
		frame.body.add_child(_companion(pieces))
	frame.body.add_child(SectionTitle.new("star", "Outfits", "%d / %d" % [App.achievements.outfits().size(), Outfits.ORDER.size()]))
	frame.body.add_child(OutfitPicker.new())
	var trophies := TrophyShelf.new()
	trophies.open.connect(func() -> void: App.router.go(App.TROPHIES, {"back": App.JOURNAL}))
	frame.body.add_child(trophies)
	frame.body.add_child(SectionTitle.new("book", "Barnaby's book", "%d / %d pages" % [App.techniques.learned_count(), Techniques.IDS.size()], Palette.WOOD))
	var book := TechniqueBook.new()
	book.page_pressed.connect(_open_page)
	frame.body.add_child(book)
	frame.body.add_child(SectionTitle.new("eye", "Board themes", "Tap to use"))
	frame.body.add_child(_themes())
	frame.body.add_child(SectionTitle.new("map", "District collections", ""))
	for entry: Array in COLLECTIONS:
		frame.body.add_child(_collection(entry))
	frame.rise_in()


func go_back() -> void:
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.dismiss()
	elif not _frame.close_sheet():
		App.router.go(App.VILLAGE)


func _open_page(id: String) -> void:
	if _sheet != null and is_instance_valid(_sheet):
		return
	var page := TechniquePage.new(id)
	_sheet = Sheet.new(page)
	page.done.connect(_sheet.dismiss)
	_sheet.closed.connect(func() -> void: _sheet = null)
	add_child(_sheet)


func _record() -> PanelContainer:
	var card := Card.panel(Card.cream(24))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	card.add_child(grid)
	grid.add_child(_stat("check", Palette.FOREST, str(App.progress.total_solved()), "Puzzles solved"))
	grid.add_child(_stat("leaf", Palette.LEAF_DARK, str(App.progress.perfect_count()), "Perfect solves"))
	grid.add_child(_stat("star", StarRow.GOLD_DARK, str(App.progress.three_star_count()), "Three-star levels"))
	grid.add_child(_stat("flame", Palette.HONEY_DARK, str(App.daily.streak()), "Day streak"))
	grid.add_child(_stat("home", Palette.WOOD, "%d / %d" % [App.restoration.restored_count(), App.restoration.buildings.size()], "Restored"))
	grid.add_child(_stat("book", Palette.WOOD, "%d / %d" % [App.techniques.learned_count(), Techniques.IDS.size()], "Techniques"))
	return card


func _stat(icon: String, color: Color, value: String, caption: String) -> PanelContainer:
	var tile := Card.panel(Card.warm(18))
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	tile.add_child(row)
	row.add_child(IconView.new(icon, color, 48))
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", -2)
	texts.add_child(UiTheme.label(value, Fonts.HEADING, Palette.INK, true, 700))
	texts.add_child(UiTheme.label(caption, Fonts.TINY, Palette.INK_SOFT, false, 700))
	row.add_child(texts)
	return tile


func _companion(pieces: PieceSet) -> PanelContainer:
	var card := Card.panel(Card.cream(22))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	card.add_child(row)
	var portrait := PieceView.new(pieces, "village")
	portrait.custom_minimum_size = Vector2(150, 150)
	row.add_child(portrait)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 6)
	texts.add_child(UiTheme.label(pieces.display_name, Fonts.HEADING, Palette.INK, true, 700))
	var note := UiTheme.label(pieces.blurb, Fonts.TINY, Palette.INK_SOFT, false, 600)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(note)
	row.add_child(texts)
	var equipped := App.piece_set() == pieces
	var use := CandyButton.new("Equipped" if equipped else "Equip", Tones.FOREST if not equipped else Tones.PEACH, "check" if equipped else "", 84)
	use.font_size = Fonts.SMALL + 2
	use.custom_minimum_size.x = 190
	use.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	use.disabled = equipped
	use.pressed.connect(func() -> void:
		App.preferences.set_value("piece_set", pieces.id)
		App.router.reload())
	row.add_child(use)
	return card


func _themes() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 12)
	flow.add_theme_constant_override("v_separation", 12)
	var current := App.board_theme().name
	for board_theme: BoardTheme in App.board_themes():
		var swatch := ThemeSwatch.new(board_theme, board_theme.name == current)
		swatch.pressed.connect(_choose_theme.bind(board_theme.name))
		_swatches.append(swatch)
		flow.add_child(swatch)
	return flow


func _choose_theme(theme_name: String) -> void:
	App.preferences.set_value("board_theme", theme_name)
	for swatch in _swatches:
		swatch.chosen = swatch.board_theme.name == theme_name
		if swatch.chosen and not UiFeedback.reduced_motion():
			Motion.pop(swatch, 1.08)


func _collection(entry: Array) -> PanelContainer:
	var info := App.find_district(entry[0])
	var card := Card.panel(Card.cream(22))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	card.add_child(row)
	var disc := RoundButton.new(entry[1], Tones.CREAM, 96, "", "")
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.focus_mode = Control.FOCUS_NONE
	row.add_child(disc)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 2)
	texts.add_child(UiTheme.label(entry[2], Fonts.BODY + 2, Palette.INK, true, 700))
	var detail := UiTheme.label(entry[3], Fonts.TINY, Palette.INK_SOFT, false, 600)
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(detail)
	var opener := App.restoration.opener_of(entry[0])
	var how := "Opens with %s" % (info.name if info != null else "a new district")
	if opener != null and not App.restoration.is_restored(opener.id):
		how = "Restore %s to open" % opener.name
	texts.add_child(Chip.new(how, "lock", Palette.CARD_PEACH, Palette.ACCENT, Fonts.TINY - 2))
	row.add_child(texts)
	return card
