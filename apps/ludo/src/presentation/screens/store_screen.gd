extends Control
## Royal Store: the wallet with a "+" for more; Boards, Dice, Pawns and Themes;
## a featured card for the tab (the finest thing not owned yet); then "Fresh
## arrivals", two to a row, each in its own colour with its 3D art and price.
## Dice open the Dice Vault, pawns the Pawn Atelier, themes their live preview.

const TABS := ["Boards", "Dice", "Pawns", "Themes"]
const KINDS := [Cosmetics.BOARD, Cosmetics.DICE, Cosmetics.PAWN, Cosmetics.TABLE]
## Card colours for the arrivals grid, by rarity.
const CARD_TINTS := {"Classic": Color("#6e7a72"), "Rare": Color("#3f6f8f"), "Epic": Color("#7a4f86"), "Legendary": Color("#5a2a5e")}

var _tab := 0
var _body: VBoxContainer


func setup(params: Dictionary) -> void:
	_tab = clampi(params.get("tab", 0), 0, TABS.size() - 1)


func _ready() -> void:
	var column := ScreenKit.tab_page(self, App.STORE)
	column.add_child(Kit.header("Royal Store", "avatar", func() -> void: App.router.go(App.PROFILE), func() -> void: App.router.go(App.COLLECTION)))
	var wallet := HBoxContainer.new()
	wallet.alignment = BoxContainer.ALIGNMENT_CENTER
	wallet.add_theme_constant_override("separation", 12)
	wallet.add_child(WalletPill.new())
	var more := PressButton.new("", "secondary", "plus", 56, 22)
	more.custom_minimum_size = Vector2(56, 56)
	more.radius = 16.0
	more.set_kind("secondary")
	more.pressed.connect(func() -> void: App.router.go(App.PASS))
	wallet.add_child(more)
	column.add_child(wallet)
	var tabs := Segmented.new(TABS, _tab, "light", [], 76)
	tabs.changed.connect(func(i: int) -> void:
		_tab = i
		_fill()
	)
	column.add_child(tabs)
	var content := ScreenKit.scroller(column, 16)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 18)
	content.add_child(_body)
	_fill()
	App.profiles.changed.connect(func(_p: Profile) -> void: _fill())


func go_back() -> void:
	for child in get_children():
		if child is StorePreview:
			child.go_back()
			return
	App.router.go(App.HOME)


func _items() -> Array:
	var kind: String = KINDS[_tab]
	if kind == Cosmetics.TABLE:
		return TableCatalog.order()
	return Cosmetics.ids_of(kind)


func _fill() -> void:
	for child in _body.get_children():
		child.queue_free()
	var items := _items()
	var featured := _featured_id(items)
	var parts: Array = [_featured(featured), Kit.section("Curated for you", "Fresh arrivals", "%d items" % items.size())]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	for id: String in items:
		if id != featured:
			grid.add_child(_card(id))
	parts.append(grid)
	for part in parts:
		_body.add_child(part)
	Kit.reveal(parts)


## The finest item not owned yet (or the finest of all once everything is owned).
func _featured_id(items: Array) -> String:
	var order := ["Classic", "Rare", "Epic", "Legendary"]
	var best: String = items[0]
	var best_score := -1
	for id: String in items:
		var score := order.find(Cosmetics.rarity_of(id)) * 10 + (0 if App.profiles.profile.owns(id) else 100) + (5 if Cosmetics.price_of(id) > 0 else 0)
		if score > best_score:
			best = id
			best_score = score
	return best


func _art(id: String) -> Texture2D:
	match Cosmetics.kind_of(id):
		Cosmetics.BOARD:
			return Art.texture("iso_board_" + id)
		Cosmetics.DICE:
			return Art.texture("iso_dice_" + id)
		Cosmetics.PAWN:
			return Art.texture("pawn_crown_" + id)
	return load("res://assets/store/%s.jpg" % id)


func _featured(id: String) -> Control:
	var rarity := Cosmetics.rarity_of(id)
	var top: Color = Color("#5a2e66") if rarity == "Legendary" else CARD_TINTS.get(rarity, Palette.BRAND).lightened(0.1)
	var card := CardButton.new(top, 0, top.darkened(0.35), 34)
	card.custom_minimum_size = Vector2(0, 400)
	card.pressed.connect(func() -> void: _open(id))
	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.clip_contents = true
	card.add_child(stage)
	var table := Cosmetics.kind_of(id) == Cosmetics.TABLE
	var art: Control
	if table:
		art = ScreenKit.rounded_image(_art(id), 26, 1.1)
		art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		art.modulate = Color(1, 1, 1, 0.9)
		stage.add_child(art)
		var shade := ScreenKit.gradient_rect(Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.75), 30)
		shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stage.add_child(shade)
	else:
		var image := TextureRect.new()
		image.texture = _art(id)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(image)
		stage.resized.connect(func() -> void:
			image.size = Vector2(stage.size.x * 0.56, stage.size.y * 0.8)
			image.position = Vector2(stage.size.x * 0.44, stage.size.y * 0.08)
			image.pivot_offset = image.size / 2.0
		)
		if not App.preferences.get_flag("reduced_motion"):
			var bob := image.create_tween().set_loops()
			bob.tween_property(image, "rotation", 0.05, 2.0).set_trans(Tween.TRANS_SINE)
			bob.tween_property(image, "rotation", -0.04, 2.0).set_trans(Tween.TRANS_SINE)
	var texts := VBoxContainer.new()
	texts.position = Vector2(30, 34)
	texts.add_theme_constant_override("separation", 12)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(texts)
	var badge := ScreenKit.tag(rarity.to_upper(), Color(0, 0, 0, 0), Palette.GOLD, 14)
	var badge_box := badge.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	badge_box.set_border_width_all(2)
	badge_box.border_color = Palette.GOLD
	badge.add_theme_stylebox_override("panel", badge_box)
	texts.add_child(badge)
	var name := Kit.title(Cosmetics.name_of(id) if not table else TableCatalog.info(id).name, 48, Color.WHITE)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.custom_minimum_size.x = 300 if not table else 560
	texts.add_child(name)
	var blurb := {Cosmetics.BOARD: "Board skin · Every seat in new colours", Cosmetics.DICE: "Dice finish · Cosmetic only", Cosmetics.PAWN: "Signature pawn · Crowned pieces", Cosmetics.TABLE: TableCatalog.info(id).blurb if table else ""}
	texts.add_child(Kit.body(blurb.get(Cosmetics.kind_of(id), ""), 19, Color(1, 1, 1, 0.7), true))
	var price := PressButton.new(Purchase.label(id), "primary", "", 64, 19)
	price.custom_minimum_size.x = 250
	price.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(price)
	return card


func _card(id: String) -> Control:
	var rarity := Cosmetics.rarity_of(id)
	var tint: Color = CARD_TINTS.get(rarity, Palette.BRAND)
	var card := CardButton.new(tint.lightened(0.05), 12, tint.darkened(0.25), 26)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if Purchase.is_equipped(id):
		card.highlight(Palette.GOLD, 4.0)
	card.pressed.connect(func() -> void: _open(id))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var plate := Control.new()
	plate.custom_minimum_size = Vector2(0, 170)
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art := _art(id)
	var table := Cosmetics.kind_of(id) == Cosmetics.TABLE
	plate.draw.connect(func() -> void:
		Smooth.rounded_rect(plate, Rect2(Vector2.ZERO, plate.size), 20, Color(1, 1, 1, 0.12))
		if art != null and not table:
			var side := minf(plate.size.x, plate.size.y) * 0.95
			plate.draw_texture_rect(art, Rect2((plate.size - Vector2(side, side)) / 2.0, Vector2(side, side)), false)
	)
	if table and art != null:
		var image := ScreenKit.rounded_image(art, 20, 1.2)
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		plate.add_child(image)
	column.add_child(plate)
	var name := UiTheme.label(Cosmetics.name_of(id), UiTheme.CAPTION, Color.WHITE, 700)
	name.clip_text = true
	column.add_child(name)
	var meta := HBoxContainer.new()
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := Kit.caps(rarity, Color(1, 1, 1, 0.65), 13)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.add_child(label)
	meta.add_child(Purchase.tag(id, true))
	column.add_child(meta)
	return card


func _open(id: String) -> void:
	match Cosmetics.kind_of(id):
		Cosmetics.DICE:
			App.router.go(App.VAULT, {"id": id})
		Cosmetics.PAWN:
			App.router.go(App.ATELIER, {"id": id})
		Cosmetics.TABLE:
			add_child(StorePreview.new(id))
		_:
			_board_sheet(id)


## A board skin up close: its 3D art, rarity and the buy or equip button.
func _board_sheet(id: String) -> void:
	var sheet := Sheet.new(Cosmetics.name_of(id))
	sheet.add(Kit.caps("%s board skin" % Cosmetics.rarity_of(id), Palette.rarity(Cosmetics.rarity_of(id)), 15))
	var image := TextureRect.new()
	image.texture = _art(id)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.custom_minimum_size = Vector2(0, 360)
	sheet.add(image)
	sheet.add(Kit.body("Every seat, tile and frame in this skin's colours, on any table.", 21, Palette.SUBTLE, true))
	var act := CtaButton.new(Purchase.label(id), "primary" if not Purchase.is_equipped(id) else "quiet", not Purchase.is_equipped(id), 92)
	act.pressed.connect(func() -> void:
		Purchase.act(self, id)
		sheet.close()
	)
	sheet.add(act)
	add_child(sheet)
