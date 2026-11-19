extends Control
## Royal Store, from the Royal Ludo Champions design: the cosmetic-only ribbon;
## category pills (Themes, Boards, Dice, Pawns; Themes open first); the featured item as a
## hero card with its art, rarity and an Unlock button on the price shelf; the
## Royal Pass and Lucky Spin side by side; rarity filters; the items two to a
## row; and the 3D Dice Vault strip. Dice open the Dice Vault, pawns the Pawn
## Atelier, table styles their live preview, boards a close-up sheet.

## [label, icon, kind]. The first is the one the Store opens on.
const TABS := [
	["Themes", "table_restaurant", Cosmetics.TABLE],
	["Boards", "dashboard", Cosmetics.BOARD],
	["Dice", "casino", Cosmetics.DICE],
	["Pawns", "token", Cosmetics.PAWN],
]
const RARITIES := ["All", "Classic", "Rare", "Epic", "Legendary"]
const SECTION := {
	Cosmetics.BOARD: ["palette", "Board Arenas"], Cosmetics.DICE: ["casino", "Dice Finishes"],
	Cosmetics.PAWN: ["token", "Signature Pawns"], Cosmetics.TABLE: ["table_restaurant", "Table Themes"],
}

var _tab := 0
var _rarity := 0
var _body: VBoxContainer


## `kind` (a Cosmetics kind) opens that category; the Store opens on Themes.
func setup(params: Dictionary) -> void:
	var kind: String = params.get("kind", TABS[0][2])
	_tab = maxi(0, TABS.map(func(t: Array) -> String: return t[2]).find(kind))


func _ready() -> void:
	_body = ScreenKit.page_scroller(HubFrame.body(self, App.STORE), 30, 30, 15)
	_fill()
	App.profiles.changed.connect(func(_p: Profile) -> void: _fill())


func go_back() -> void:
	for child in get_children():
		if child is StorePreview:
			child.go_back()
			return
	App.router.go(App.HOME)


func _kind() -> String:
	return TABS[_tab][2]


func _items() -> Array:
	if _kind() == Cosmetics.TABLE:
		return TableCatalog.order()
	return Cosmetics.ids_of(_kind())


func _fill() -> void:
	for child in _body.get_children():
		child.queue_free()
	var items := _items()
	var featured := _featured_id(items)
	var parts: Array = [_ribbon(), _tabs(), _hero(featured), _offers(), _filters(items.size()), _grid(items, featured)]
	if _kind() != Cosmetics.DICE:
		parts.append(_dice_vault())
	for part in parts:
		_body.add_child(part)


# ---------- top ----------

func _ribbon() -> Control:
	var panel := PanelContainer.new()
	var box := UiTheme.card(Color(Palette.HIGH, 0.7), UiTheme.PILL, 6)
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.content_margin_top = 7
	box.content_margin_bottom = 7
	panel.add_theme_stylebox_override("panel", box)
	var row := Kit.hbox(7)
	panel.add_child(row)
	row.add_child(Symbol.new("verified", 30, Palette.GOLD_DIM, true))
	var line := Royal.caps("100% cosmetic only · Zero pay-to-win", UiTheme.LABEL_SM, Palette.ON_SURFACE)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.clip_text = true
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(line)
	row.add_child(Symbol.new("shield", 26, Palette.PRIMARY))
	row.add_child(Royal.caps("Fair dice", 17, Palette.ON_VARIANT))
	return panel


## The four category pills, sharing the row so every one is in full view
## (the count is shown below, as "N Available").
func _tabs() -> Control:
	var row := Kit.hbox(7)
	for i in TABS.size():
		var spec: Array = TABS[i]
		var pill := _pill(spec[0], spec[1], i == _tab, UiTheme.LABEL_MD, func() -> void:
			_tab = i
			_rarity = 0
			_fill()
		, Palette.ON_VARIANT, true)
		row.add_child(pill)
	return row


## A pill button: gold with dark text when on, dark surface otherwise. A `fill`
## pill shares its row's width and centres its icon and text.
func _pill(text: String, icon: String, on: bool, font_size: int, action: Callable, off_ink := Palette.ON_VARIANT, fill := false) -> Control:
	var font := UiTheme.display_font(700)
	var icon_size := font_size * 1.3 if icon != "" else 0.0
	var content := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + (icon_size + 7 if icon != "" else 0.0)
	var pill := Control.new()
	pill.custom_minimum_size = Vector2(0.0 if fill else content + 44, font_size * 2.6)
	if fill:
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.mouse_filter = Control.MOUSE_FILTER_STOP
	pill.draw.connect(func() -> void:
		var rect := Rect2(Vector2.ZERO, pill.size)
		if on:
			Smooth.rounded_rect(pill, Rect2(rect.position + Vector2(0, 3), rect.size), rect.size.y / 2.0, Color(0, 0, 0, 0.35))
		Smooth.rounded_rect(pill, rect, rect.size.y / 2.0, Palette.SECONDARY_C if on else Palette.CONTAINER)
		var ink := Palette.ON_SECONDARY_C if on else off_ink
		var x := maxf(10.0, (rect.size.x - content) / 2.0) if fill else 22.0
		if icon != "":
			Symbol.paint(pill, icon, Vector2(x + icon_size / 2.0, rect.size.y / 2.0), icon_size, ink, on)
			x += icon_size + 7
		pill.draw_string(font, Vector2(x, rect.size.y / 2.0 + font_size * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)
	)
	pill.gui_input.connect(func(event: InputEvent) -> void:
		var tap := event as InputEventMouseButton
		if tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT and not on:
			App.feedback.tap()
			action.call()
	)
	return pill


# ---------- the featured item ----------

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


## The featured item as the hero card.
func _hero(id: String) -> Control:
	var card := StoreItems.hero_card(id, TABS[_tab][0].trim_suffix("s"), func() -> void: Purchase.act(self, id))
	card.pressed.connect(func() -> void: _open(id))
	return card


# ---------- offers ----------

## The Royal Pass and Lucky Spin, as the design's two small offer cards.
func _offers() -> Control:
	var row := Kit.hbox(22)
	var ready := App.profiles.claimable_count()
	var pass_card := _offer(Royal.tag("Season %d" % App.profiles.season(), Palette.TERTIARY_C, Palette.ON_TERTIARY), "workspace_premium", Palette.SECONDARY_C,
		"Royal Pass", "%d rewards ready" % ready if ready > 0 else "Free and royal rewards", "Open", "primary")
	pass_card.pressed.connect(func() -> void: App.router.go(App.PASS))
	row.add_child(pass_card)
	var daily := App.profiles.can_spin()
	var spin := _offer(Royal.tag("Daily", Palette.PRIMARY_C, Palette.ON_PRIMARY_C), "toys", Palette.PRIMARY_C,
		"Lucky Spin", "%d spins a day, the first free" % LuckySpin.PER_DAY, "Spin now" if daily else "Tomorrow", "primary" if daily else "light")
	spin.pressed.connect(func() -> void: add_child(CoinsSheet.new(self)))
	row.add_child(spin)
	return row


func _offer(tag: Control, icon: String, wash: Color, title: String, line: String, button: String, kind: String) -> CardButton:
	var card := CardButton.new(Palette.HIGH, 22, Color.TRANSPARENT, UiTheme.RADIUS, 0.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.glow(Vector2(1, 0), Vector2(-20, 20), 90, Color(wash, 0.22))
	var column := Kit.vbox(4, true)
	card.add_child(column)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tag)
	top.add_child(Symbol.new(icon, 37, Palette.GOLD_DIM))
	column.add_child(Royal.gap(7))
	column.add_child(Royal.head(title, 28, Palette.ON_SURFACE, 700))
	column.add_child(Royal.text(line, UiTheme.BODY_SM, Palette.ON_VARIANT))
	column.add_child(Royal.gap(15))
	var go := PressButton.new(button, kind, "", 56, UiTheme.LABEL_SM)
	go.radius = 28.0
	go.set_kind(kind)
	go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(go)
	return card


# ---------- the items ----------

func _filters(count: int) -> Control:
	var column := Kit.vbox(15)
	var spec: Array = SECTION[_kind()]
	var head := HBoxContainer.new()
	column.add_child(head)
	var title := Royal.icon_label(spec[0], Royal.head(spec[1], UiTheme.HEAD_SM, Palette.ON_SURFACE, 700), Palette.GOLD_DIM, 44, false, 7)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var available := Royal.text("%d Available" % count, UiTheme.BODY_SM, Palette.OUTLINE)
	available.clip_text = false
	available.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(available)
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.custom_minimum_size = Vector2(0, 52)
	column.add_child(scroll)
	var row := Kit.hbox(7)
	scroll.add_child(row)
	for i in RARITIES.size():
		var label: String = RARITIES[i] if i > 0 else "All %s" % TABS[_tab][0]
		row.add_child(_pill(label, "", i == _rarity, UiTheme.LABEL_SM, func() -> void:
			_rarity = i
			_fill()
		, Palette.GOLD_DIM if RARITIES[i] == "Legendary" else Palette.ON_VARIANT))
	return column


func _grid(items: Array, featured: String) -> Control:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 22)
	for id: String in items:
		if id == featured and _rarity == 0:
			continue
		if _rarity > 0 and Cosmetics.rarity_of(id) != RARITIES[_rarity]:
			continue
		grid.add_child(_card(id))
	return grid


func _card(id: String) -> Control:
	var card := StoreItems.item_card(id, func() -> void: Purchase.act(self, id))
	card.pressed.connect(func() -> void: _open(id))
	return card


# ---------- the dice vault ----------

## Every dice finish in a sideways strip; each opens the Dice Vault.
func _dice_vault() -> Control:
	var column := Kit.vbox(7)
	var head := HBoxContainer.new()
	column.add_child(head)
	var title := Royal.icon_label("casino", Royal.head("3D Dice Vault", UiTheme.HEAD_SM, Palette.ON_SURFACE, 700), Palette.GOLD_DIM, 44, false, 7)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var ids := Cosmetics.ids_of(Cosmetics.DICE)
	var count := Royal.text("%d finishes" % ids.size(), UiTheme.BODY_SM, Palette.OUTLINE)
	count.clip_text = false
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(count)
	column.add_child(Royal.text("Collectible dice with their own look, every roll still fair", UiTheme.BODY_SM, Palette.ON_VARIANT))
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	column.add_child(scroll)
	var row := Kit.hbox(22)
	scroll.add_child(Kit.pad(row, 0, 15, 0, 22))
	for id: String in ids:
		row.add_child(_dice(id))
	return column


func _dice(id: String) -> Control:
	var card := CardButton.new(Palette.CONTAINER, 22, Color.TRANSPARENT, UiTheme.RADIUS, 0.0)
	card.custom_minimum_size = Vector2(266, 0)
	card.pressed.connect(func() -> void: App.router.go(App.VAULT, {"id": id}))
	var column := Kit.vbox(4, true)
	card.add_child(column)
	var art := StoreItems.art_of(id)
	var tray := Control.new()
	tray.custom_minimum_size = Vector2(118, 118)
	tray.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.draw.connect(func() -> void:
		Smooth.rounded_rect(tray, Rect2(Vector2.ZERO, tray.size), 30, Palette.LOW)
		if art != null:
			tray.draw_texture_rect(art, Rect2(Vector2(14, 14), tray.size - Vector2(28, 28)), false)
		if Purchase.is_equipped(id):
			Smooth.circle(tray, Vector2(tray.size.x - 12, 12), 7, Palette.MINT)
	)
	column.add_child(tray)
	column.add_child(Royal.gap(11))
	var name := Royal.head(Cosmetics.name_of(id), UiTheme.LABEL_MD, Palette.ON_SURFACE, 700)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.clip_text = true
	column.add_child(name)
	var rarity := Royal.text(Cosmetics.rarity_of(id), 20, Palette.rarity(Cosmetics.rarity_of(id)).lightened(0.3))
	rarity.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(rarity)
	column.add_child(Royal.gap(15))
	var owned := App.profiles.profile.owns(id)
	var equipped := Purchase.is_equipped(id)
	var gems := Cosmetics.currency_of(id) == Cosmetics.GEMS
	var label := "Equipped" if equipped else ("Equip" if owned else ("Pass" if Cosmetics.price_of(id) <= 0 else CurrencyChip.format(Cosmetics.price_of(id))))
	var kind := "quiet" if equipped else ("light" if owned or Cosmetics.price_of(id) <= 0 else ("secondary" if gems else "primary"))
	var icon := "" if equipped or owned or Cosmetics.price_of(id) <= 0 else ("diamond" if gems else "monetization_on")
	var go := PressButton.new(label, kind, icon, 52, 19)
	go.radius = 26.0
	go.set_kind(kind)
	go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(go)
	return card


# ---------- opening an item ----------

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
	sheet.add(Kit.caps("%s board skin" % Cosmetics.rarity_of(id), Palette.rarity(Cosmetics.rarity_of(id)).lightened(0.3), 15))
	var image := TextureRect.new()
	image.texture = StoreItems.art_of(id)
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
