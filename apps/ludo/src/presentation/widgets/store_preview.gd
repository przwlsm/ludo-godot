class_name StorePreview
extends Control
## A theme's world, live: its board fills the screen (a 3D diorama turns
## slowly so the player can see all of it), with its name and story on top and
## the price or "Use" at the bottom. Buying plays a fanfare and puts it straight to use.

var _id: String
var _action: PressButton
var _diorama: BoardSurface


func _init(id: String) -> void:
	_id = id
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var t := TableCatalog.info(_id)
	_diorama = TableCatalog.create_board(_id)
	if _diorama is Board3DView:
		_diorama.showcase = true
	add_child(_diorama)
	var colors: Array[String] = []
	colors.assign(PlayerColors.CLASSIC)
	_diorama.show_state(GameEngine.create_game(colors))
	_diorama.face("RED", 4)

	var column := ScreenKit.page(self, 22, 18, 22)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	var close := ScreenKit.icon_button("close", 72)
	close.pressed.connect(_close)
	top.add_child(close)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	var name := UiTheme.display_label(t.name, UiTheme.TITLE, Color.WHITE, 900)
	name.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	name.add_theme_constant_override("shadow_offset_y", 3)
	titles.add_child(name)
	titles.add_child(ScreenKit.tag(Cosmetics.rarity_of(_id).to_upper(), Palette.rarity(Cosmetics.rarity_of(_id)), Palette.ON_COLOR, 16))
	top.add_child(titles)
	column.add_child(top)

	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(space)
	space.resized.connect(func() -> void: _diorama.fit_to(Rect2(space.global_position - global_position, space.size).grow(-10)))

	var panel := PanelContainer.new()
	var box := UiTheme.card(Color(Palette.NAVY_RIM, 0.88), 28, 12, Color(1, 1, 1, 0.12))
	box.set_content_margin_all(22)
	panel.add_theme_stylebox_override("panel", box)
	column.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	panel.add_child(body)
	var blurb := UiTheme.label(t.blurb, UiTheme.LABEL, Palette.ON_NAVY_MUTED)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(blurb)
	var features := UiTheme.label(TableCatalog.features(_id), UiTheme.CAPTION - 2, Palette.GOLD_LIGHT, 700)
	features.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(features)
	_action = PressButton.new("", "primary", "", 96, UiTheme.TITLE)
	_action.pressed.connect(_on_action)
	body.add_child(_action)
	_paint()

	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


func go_back() -> void:
	_close()


func _paint() -> void:
	var profile := App.profiles.profile
	if profile.table == _id:
		_action.set_kind("quiet")
		_action.set_label("In use")
		_action.set_enabled(false)
	elif profile.owns(_id):
		_action.set_kind("success")
		_action.set_label("Use this theme")
	else:
		var gems := Cosmetics.currency_of(_id) == Cosmetics.GEMS
		var price := CurrencyChip.format(Cosmetics.price_of(_id))
		_action.set_kind("primary")
		_action.set_label("Buy for %s %s" % [price, "gems" if gems else "coins"])


func _on_action() -> void:
	var profile := App.profiles.profile
	if profile.owns(_id):
		App.profiles.equip(_id)
		App.feedback.reward()
		ScreenKit.toast(self, "%s is now your table" % Cosmetics.name_of(_id), "check")
		_paint()
		return
	if App.profiles.buy(_id):
		App.profiles.equip(_id)
		App.feedback.win()
		var confetti := Confetti.new(size.x)
		add_child(confetti)
		confetti.position = Vector2(size.x / 2.0, -20)
		ScreenKit.toast(self, "Unlocked %s!" % Cosmetics.name_of(_id), "crown")
		_paint()
	else:
		var gems := Cosmetics.currency_of(_id) == Cosmetics.GEMS
		ScreenKit.toast(self, "Not enough %s yet: win matches and spin daily" % ("gems" if gems else "coins"), "gem" if gems else "coin")


func _close() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.18)
	tween.tween_callback(queue_free)
