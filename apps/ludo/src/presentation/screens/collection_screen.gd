class_name CollectionScreen
extends Control
## Collection Room: the throne you pick stands in a spotlight under an arch,
## turning slowly; below, Thrones, Medals and Showcase. Thrones are the eight
## halls (gold arches won, "?" still to win); medals are milestones earned by
## playing; the showcase is every cosmetic owned. Room visibility decides
## whether friends can visit (with online play).

## Medals: [id, name, what it takes, stat, target].
const MEDALS := [
	["first", "First Roll", "Play your first match", "games", 1],
	["regular", "Regular", "Play 25 matches", "games", 25],
	["veteran", "Veteran", "Play 100 matches", "games", 100],
	["winner", "Winner", "Win a match", "wins", 1],
	["champion", "Champion", "Win 25 matches", "wins", 25],
	["streak", "Hot Hand", "Win 3 in a row", "best_streak", 3],
	["unstoppable", "Unstoppable", "Win 7 in a row", "best_streak", 7],
	["throne", "Crowned", "Win a cup", "thrones", 1],
]

var _selected := ""
var _spot: Control
var _caption: Label
var _detail: Label
var _grid: GridContainer
var _tab := 0


func _ready() -> void:
	add_child(EmeraldBackdrop.new(Vector2(0.5, 0.22), false))
	var column := Kit.page(self, 14, 18)
	column.add_child(Kit.header("Collection Room", "back", go_back, func() -> void: App.router.go(App.THRONE), true))
	var content := ScreenKit.scroller(column, 16)
	var spotlight := _spotlight()
	content.add_child(spotlight)
	var tabs := Segmented.new(["Thrones", "Medals", "Showcase"], 0, "dark", [], 82)
	tabs.changed.connect(func(i: int) -> void:
		_tab = i
		_fill()
	)
	content.add_child(tabs)
	_grid = GridContainer.new()
	_grid.columns = 4
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	content.add_child(_grid)
	var visibility := _visibility()
	content.add_child(visibility)
	var best := ""
	for hall: Dictionary in Cups.HALLS:
		if App.profiles.profile.thrones.has(hall.id):
			best = hall.id
	_show(best if best != "" else Cups.HALLS[0].id)
	_fill()
	Kit.reveal([spotlight, tabs, _grid, visibility])


func go_back() -> void:
	App.router.go(App.PROFILE)


func _spotlight() -> Control:
	var panel := PanelContainer.new()
	var box := UiTheme.card(Color(0, 0, 0, 0.25), 34, 0, Palette.EMERALD_LINE)
	box.set_content_margin_all(0)
	box.set_border_width_all(2)
	panel.add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	panel.add_child(column)
	_spot = Control.new()
	_spot.custom_minimum_size = Vector2(0, 470)
	_spot.clip_contents = true
	_spot.draw.connect(func() -> void:
		var c := Vector2(_spot.size.x / 2.0, 0)
		var beam := PackedVector2Array([c + Vector2(-60, 0), c + Vector2(60, 0), c + Vector2(220, _spot.size.y), c + Vector2(-220, _spot.size.y)])
		Smooth.polygon(_spot, beam, Color(1, 0.95, 0.75, 0.06))
		Textures.draw_at(_spot, Textures.soft(), Vector2(c.x, _spot.size.y * 0.62), Vector2(260, 200), Color(0.6, 0.9, 0.65, 0.16))
	)
	column.add_child(_spot)
	_caption = Kit.caps("", Palette.GOLD, 16)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_caption)
	_detail = Kit.body("", 18, Palette.EMERALD_MUTED)
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_detail)
	var pad := Control.new()
	pad.custom_minimum_size.y = 18
	column.add_child(pad)
	return panel


func _show(hall_id: String) -> void:
	_selected = hall_id
	for child in _spot.get_children():
		child.queue_free()
	var hall: Dictionary = Cups.hall(hall_id)
	var won: bool = App.profiles.profile.thrones.has(hall_id)
	var showcase := Showcase3D.new(ThroneModel.build(hall_id), 13.5, 2.2)
	showcase.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# A throne still to win stands in shadow.
	showcase.modulate = Color.WHITE if won else Color(0.45, 0.5, 0.48, 0.85)
	_spot.add_child(showcase)
	_caption.text = ("%s throne" % Kit.hall_short(hall)).to_upper() if won else "%s THRONE · LOCKED" % Kit.hall_short(hall).to_upper()
	_detail.text = "Won in the %s cup" % hall.name if won else "Win the %s cup to claim it" % hall.name
	App.feedback.tap()


func _fill() -> void:
	for child in _grid.get_children():
		child.queue_free()
	match _tab:
		0:
			for hall: Dictionary in Cups.HALLS:
				_grid.add_child(_throne_tile(hall))
		1:
			for medal: Array in MEDALS:
				_grid.add_child(_medal_tile(medal))
		_:
			var owned := App.profiles.profile.owned.filter(func(id: String) -> bool: return Cosmetics.kind_of(id) != Cosmetics.TABLE or Purchase.is_equipped(id))
			for id: String in owned:
				_grid.add_child(_item_tile(id))


func _tile(label: String) -> Array:
	var card := Kit.card(true, 8)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.y = 170
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 4)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)
	var art := Control.new()
	art.custom_minimum_size = Vector2(0, 118)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(art)
	var name := Kit.body(label, 16, Palette.EMERALD_MUTED)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.clip_text = true
	column.add_child(name)
	return [card, art]


func _throne_tile(hall: Dictionary) -> Control:
	var parts := _tile(Kit.hall_short(hall))
	var card: CardButton = parts[0]
	var art: Control = parts[1]
	var won: bool = App.profiles.profile.thrones.has(hall.id)
	art.draw.connect(func() -> void:
		var w := 76.0
		Arch.paint(art, Rect2(Vector2((art.size.x - w) / 2.0, 6), Vector2(w, w * 1.35)), "won" if won else "locked", "", false, ThroneStyles.color(hall.id, "top").lightened(0.1))
		Icon.paint(art, "throne", Rect2(Vector2(art.size.x / 2.0 - 20, 6 + w * 0.62 - 20), Vector2(40, 40)), Color(1, 1, 1, 0.95 if won else 0.6))
	)
	if hall.id == _selected:
		card.highlight(Palette.GOLD, 3.0)
	card.pressed.connect(func() -> void:
		_show(hall.id)
		_fill()
	)
	return card


func _medal_tile(medal: Array) -> Control:
	var parts := _tile(medal[1])
	var card: CardButton = parts[0]
	var art: Control = parts[1]
	var profile := App.profiles.profile
	var value: int = profile.thrones.size() if medal[3] == "thrones" else profile.get(medal[3])
	var earned: bool = value >= medal[4]
	art.draw.connect(func() -> void:
		var c := Vector2(art.size.x / 2.0, 62)
		Smooth.circle(art, c, 44, Color(Palette.GOLD, 0.18) if earned else Color(1, 1, 1, 0.04))
		Icon.paint(art, "medal", Rect2(c - Vector2(34, 36), Vector2(68, 68)), Palette.GOLD if earned else Color(1, 1, 1, 0.22))
	)
	card.pressed.connect(func() -> void:
		ScreenKit.toast(self, "%s: %s (%d / %d)" % [medal[1], medal[2], mini(value, medal[4]), medal[4]], "check" if earned else "lock")
	)
	return card


func _item_tile(id: String) -> Control:
	var parts := _tile(Cosmetics.name_of(id))
	var card: CardButton = parts[0]
	var art: Control = parts[1]
	var picture: Texture2D
	match Cosmetics.kind_of(id):
		Cosmetics.BOARD:
			picture = Art.texture("iso_board_" + id)
		Cosmetics.DICE:
			picture = Art.texture("iso_dice_" + id)
		Cosmetics.PAWN:
			picture = Art.texture("pawn_crown_" + id)
		_:
			picture = load("res://assets/store/%s.jpg" % id)
	art.draw.connect(func() -> void:
		if picture != null:
			var side := 108.0
			art.draw_texture_rect(picture, Rect2(Vector2((art.size.x - side) / 2.0, 4), Vector2(side, side)), false)
	)
	if Purchase.is_equipped(id):
		card.highlight(Palette.GOLD, 3.0)
	card.pressed.connect(func() -> void: Purchase.act(self, id))
	return card


func _visibility() -> Control:
	var panel := Kit.panel(true, 26, 20)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	panel.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 2)
	row.add_child(texts)
	texts.add_child(Kit.caps("Room visibility", Palette.EMERALD_TEXT, 15))
	texts.add_child(Kit.body("Friends can visit your collection", 18, Palette.EMERALD_MUTED))
	var toggle := Toggle.new(App.preferences.get_flag("room_public"))
	toggle.toggled.connect(func(on: bool) -> void: App.preferences.set_flag("room_public", on))
	row.add_child(toggle)
	return panel
