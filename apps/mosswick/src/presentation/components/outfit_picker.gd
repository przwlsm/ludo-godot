class_name OutfitPicker
extends HFlowContainer
## The panda outfits in the Journal: "District dress" (each district its own)
## and every outfit, worn ones ringed, locked ones faded with how to earn
## them. A tap saves the choice; boards follow it from the next puzzle.

const TILE := Vector2(190, 262)

var _tiles := {}  # outfit ("" = district dress) -> Button


func _init() -> void:
	add_theme_constant_override("h_separation", 12)
	add_theme_constant_override("v_separation", 12)
	var owned := App.achievements.outfits()
	add_child(_tile("", "District dress", true, "Each district its own"))
	for outfit: String in Outfits.ORDER:
		if App.piece_set() == null or App.piece_set().accessory(outfit) == null:
			continue
		var unlocker := App.achievements.unlocker_of(outfit)
		var how: String = unlocker.get("detail", "") if not owned.has(outfit) else ""
		add_child(_tile(outfit, Outfits.name_of(outfit), owned.has(outfit), how))
	_light(App.preferences.text("outfit"))


func _tile(outfit: String, title: String, owned: bool, how: String) -> Button:
	var tile := Button.new()
	tile.custom_minimum_size = TILE
	tile.focus_mode = Control.FOCUS_ACCESSIBILITY
	tile.accessibility_name = title + ("" if owned else ", locked: " + how)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 2)
	tile.add_child(column)
	var portrait := PieceView.new(App.piece_set(), outfit if outfit != "" else "village")
	portrait.custom_minimum_size = Vector2(0, 130)
	column.add_child(portrait)
	var name_label := UiTheme.label(title, Fonts.TINY + 1, Palette.INK, false, 800)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(name_label)
	if not owned:
		tile.modulate = Color(1, 1, 1, 0.55)
		var lock := UiTheme.label(how, Fonts.TINY - 4, Palette.INK_SOFT, false, 700)
		lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		column.add_child(lock)
	tile.pressed.connect(func() -> void:
		UiFeedback.tap()
		if owned:
			App.preferences.set_value("outfit", outfit)
			_light(outfit)
			if not UiFeedback.reduced_motion():
				Motion.pop(tile, 1.08)
			portrait.appear())
	_tiles[outfit] = tile
	return tile


func _light(chosen: String) -> void:
	if not App.achievements.outfits().has(chosen):
		chosen = ""
	for outfit: String in _tiles:
		var style := Card.cream(10)
		if outfit == chosen:
			style.border_color = Palette.FOREST
			style.set_border_width_all(5)
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			_tiles[outfit].add_theme_stylebox_override(state, style)
