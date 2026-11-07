class_name StoreItems
## Store items as cards: the featured hero card and the two-to-a-row item card,
## with each item's art, name, line, price and button text. The cards only
## show; the screen decides what a tap opens and runs the purchase.


static func art_of(id: String) -> Texture2D:
	match Cosmetics.kind_of(id):
		Cosmetics.BOARD:
			return Art.texture("iso_board_" + id)
		Cosmetics.DICE:
			return Art.texture("iso_dice_" + id)
		Cosmetics.PAWN:
			return Art.texture("pawn_crown_" + id)
	return load("res://assets/store/%s.jpg" % id)


static func name_of(id: String) -> String:
	return TableCatalog.info(id).name if Cosmetics.kind_of(id) == Cosmetics.TABLE else Cosmetics.name_of(id)


static func blurb_of(id: String) -> String:
	match Cosmetics.kind_of(id):
		Cosmetics.BOARD:
			return "Every seat, tile and frame in new colours"
		Cosmetics.DICE:
			return "A new finish for every roll · cosmetic only"
		Cosmetics.PAWN:
			return "Crowned pieces for your seat"
	return TableCatalog.info(id).blurb


## The price as an icon and number, or what the player already has.
static func price_tag(id: String, font_size: int) -> Control:
	var profile := App.profiles.profile
	if Purchase.is_equipped(id):
		return Royal.icon_label("check_circle", Royal.head("Equipped", font_size, Palette.MINT, 700), Palette.MINT, font_size, true, 7)
	if profile.owns(id):
		return Royal.icon_label("lock_open", Royal.head("Owned", font_size, Palette.MINT, 700), Palette.MINT, font_size, false, 7)
	var amount := Cosmetics.price_of(id)
	if amount <= 0:
		return Royal.icon_label("workspace_premium", Royal.head("Free", font_size, Palette.SECONDARY, 700), Palette.GOLD_DIM, font_size, true, 7)
	var gems := Cosmetics.currency_of(id) == Cosmetics.GEMS
	return Royal.icon_label("diamond" if gems else "monetization_on", Royal.head(CurrencyChip.format(amount), font_size, Palette.ON_SURFACE if gems else Palette.SECONDARY_FIXED, 700), Palette.SKY if gems else Palette.GOLD_DIM, font_size, false, 7)


static func action_text(id: String) -> String:
	if Purchase.is_equipped(id):
		return "Equipped"
	if App.profiles.profile.owns(id):
		return "Equip"
	return "Unlock Now" if Cosmetics.price_of(id) > 0 else "Royal Pass"


## The hero card: the art in a tall frame fading into the card, the rarity tag,
## a Preview button, the name and line, then the price shelf. Tapping the
## card or its eye emits `pressed`; Unlock calls `on_buy`.
static func hero_card(id: String, category: String, on_buy: Callable) -> CardButton:
	var card := CardButton.new(Palette.LOW, 0, Color.TRANSPARENT, UiTheme.RADIUS_LG, 0.0)
	card.clip_contents = true
	var column := Kit.vbox(0, true)
	card.add_child(column)
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(0, 414)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.clip_contents = true
	column.add_child(frame)
	var table := Cosmetics.kind_of(id) == Cosmetics.TABLE
	if table:
		var photo := ScreenKit.rounded_image(art_of(id), UiTheme.RADIUS_LG, 1.05)
		photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		photo.modulate = Color(1, 1, 1, 0.8)
		frame.add_child(photo)
	else:
		frame.draw.connect(func() -> void: Royal.half_rounded(frame, Rect2(Vector2.ZERO, frame.size), UiTheme.RADIUS_LG, Palette.LOWEST))
		var image := TextureRect.new()
		image.texture = art_of(id)
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		image.offset_top = 30
		image.offset_bottom = -90
		image.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(image)
	var fade := ScreenKit.gradient_rect(Color(Palette.LOW, 0.0), Palette.LOW, 0)
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(fade)
	var rarity := Cosmetics.rarity_of(id)
	var badge := Royal.tag("%s · %s" % [rarity, category], Color(Palette.LOWEST, 0.8), Palette.GOLD_DIM)
	badge.position = Vector2(15, 15)
	frame.add_child(badge)
	var preview := Royal.tag("Preview", Palette.PRIMARY_C, Palette.ON_PRIMARY_C, UiTheme.LABEL_SM, "visibility")
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(preview)
	frame.resized.connect(func() -> void: preview.position = Vector2(frame.size.x - preview.size.x - 15, 15))
	var texts := Kit.vbox(2, true)
	texts.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	texts.offset_left = 30
	texts.offset_right = -30
	texts.offset_top = -150
	texts.offset_bottom = -15
	texts.alignment = BoxContainer.ALIGNMENT_END
	frame.add_child(texts)
	texts.add_child(Royal.caps("Featured", UiTheme.LABEL_SM, Palette.SECONDARY_FIXED))
	texts.add_child(Royal.head(name_of(id), UiTheme.HEAD_MD, Palette.ON_SURFACE, 700))
	texts.add_child(Royal.text(blurb_of(id), UiTheme.BODY_SM, Palette.ON_VARIANT))
	var shelf := PanelContainer.new()
	var box := UiTheme.card(Color(Palette.HIGH, 0.9), 0, 0)
	box.corner_radius_bottom_left = UiTheme.RADIUS_LG
	box.corner_radius_bottom_right = UiTheme.RADIUS_LG
	box.set_content_margin_all(30)
	shelf.add_theme_stylebox_override("panel", box)
	shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(shelf)
	var row := Kit.hbox(15)
	shelf.add_child(row)
	var price := price_tag(id, UiTheme.HEAD_SM)
	price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(price)
	var eye := ScreenKit.icon_button("visibility", 74)
	eye.set_kind("icon")
	eye.pressed.connect(card.pressed.emit)
	row.add_child(eye)
	var unlock := PressButton.new(action_text(id), "primary" if not Purchase.is_equipped(id) else "quiet", "shopping_bag", 78, UiTheme.LABEL_MD)
	unlock.radius = 39.0
	unlock.set_kind("primary" if not Purchase.is_equipped(id) else "quiet")
	unlock.custom_minimum_size.x = 250
	unlock.pressed.connect(on_buy)
	row.add_child(unlock)
	return card


## An item: its art with the rarity (and equipped) tag, its name and line, and
## the price with a Buy button, or "In Inventory". Tapping the card emits
## `pressed`; Buy calls `on_buy`.
static func item_card(id: String, on_buy: Callable) -> CardButton:
	var rarity := Cosmetics.rarity_of(id)
	var card := CardButton.new(Palette.CONTAINER, 0, Color.TRANSPARENT, UiTheme.RADIUS, 0.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.clip_contents = true
	var column := Kit.vbox(0, true)
	card.add_child(column)
	var plate := Control.new()
	plate.custom_minimum_size = Vector2(0, 237)
	plate.clip_contents = true
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(plate)
	var art := art_of(id)
	if Cosmetics.kind_of(id) == Cosmetics.TABLE:
		var photo := ScreenKit.rounded_image(art, UiTheme.RADIUS, 1.15)
		photo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		plate.add_child(photo)
	else:
		plate.draw.connect(func() -> void:
			Royal.half_rounded(plate, Rect2(Vector2.ZERO, plate.size), UiTheme.RADIUS, Palette.LOWEST)
			if art != null:
				var side := minf(plate.size.x, plate.size.y) * 0.92
				plate.draw_texture_rect(art, Rect2((plate.size - Vector2(side, side)) / 2.0, Vector2(side, side)), false)
		)
	var tint: Color = Palette.rarity(rarity)
	var badge := Royal.tag("%s rarity" % rarity if rarity != "Classic" else "Classic", Color(tint, 0.95) if rarity != "Classic" else Color(Palette.HIGHEST, 0.9), Palette.ON_SECONDARY_C if rarity == "Legendary" else Palette.ON_SURFACE, 17)
	badge.position = Vector2(15, 15)
	plate.add_child(badge)
	if Purchase.is_equipped(id):
		var equipped := Royal.tag("Equipped", Palette.MINT, Palette.LOWEST, 17, "check")
		plate.add_child(equipped)
		plate.resized.connect(func() -> void: equipped.position = plate.size - equipped.size - Vector2(15, 15))
	var info := Kit.vbox(2, true)
	var pad := Kit.pad(info, 15, 15, 15, 15)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(pad)
	info.add_child(Royal.text(name_of(id), UiTheme.LABEL_LG, Palette.ON_SURFACE, false, 700))
	(info.get_child(0) as Label).add_theme_font_override("font", UiTheme.display_font(700))
	info.add_child(Royal.text(blurb_of(id), UiTheme.BODY_SM, Palette.ON_VARIANT))
	info.add_child(Royal.gap(15))
	var foot := HBoxContainer.new()
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_child(foot)
	var profile := App.profiles.profile
	if profile.owns(id):
		var held := Royal.head("Equipped" if Purchase.is_equipped(id) else "In Inventory", UiTheme.LABEL_SM, Palette.MINT, 700)
		held.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(held)
		foot.add_child(Symbol.new("lock_open", 26, Palette.OUTLINE))
	else:
		var price := price_tag(id, UiTheme.LABEL_MD)
		price.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot.add_child(price)
		if Cosmetics.price_of(id) > 0:
			var gems := Cosmetics.currency_of(id) == Cosmetics.GEMS
			var buy := PressButton.new("Buy", "secondary" if gems else "primary", "", 52, 20)
			buy.radius = 26.0
			buy.set_kind("secondary" if gems else "primary")
			buy.custom_minimum_size.x = 96
			buy.pressed.connect(on_buy)
			foot.add_child(buy)
	return card
