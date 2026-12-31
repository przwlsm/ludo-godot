class_name BuildingCard
extends Button
## One village building in the Village screen's restore row (night glass
## with a gold edge): its picture with as much moss as is left, its name,
## the perk it gives, and either "Restored", its puzzles solved ("7 / 10")
## while it is being cleared (it glows green), or a lock while earlier
## buildings wait.

const CARD_SIZE := Vector2(250, 330)

var building: Building


## `solved`: puzzles solved in its chapter (of Restoration.PUZZLES_EACH).
func _init(p_building: Building, restored: bool, is_next: bool, solved: int, style_index := 0) -> void:
	building = p_building
	var needed := Restoration.PUZZLES_EACH
	focus_mode = Control.FOCUS_ACCESSIBILITY
	accessibility_name = building.name
	accessibility_description = "Restored" if restored else ("%d of %d puzzles solved" % [solved, needed] if is_next else "Locked")
	custom_minimum_size = CARD_SIZE
	var style := Card.glass(14)
	style.bg_color = Color(Palette.GLASS.lightened(0.06), 0.9)
	style.shadow_size = 0
	style.set_corner_radius_all(int(Palette.RADIUS_SMALL + 6))
	if is_next:
		style.border_color = Palette.LEAF.lightened(0.15)
		style.set_border_width_all(3)
		style.shadow_color = Color(Palette.LEAF, 0.35)
		style.shadow_size = 16
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, style)
	pressed.connect(UiFeedback.tap)
	resized.connect(func() -> void: pivot_offset = size / 2.0)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	column.offset_left = 14
	column.offset_top = 14
	column.offset_right = -14
	column.offset_bottom = -14
	column.add_theme_constant_override("separation", 6)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var art := BuildingArt.new(building.id, style_index, 1.0 if restored else 0.3 * solved / needed, 0.0 if restored else 1.0 - float(solved) / needed)
	art.custom_minimum_size = Vector2(0, 160)
	if not restored and not is_next:
		art.modulate = Color(1, 1, 1, 0.55)
	column.add_child(art)
	var title := UiTheme.label(building.name, Fonts.SMALL + 1, Palette.NIGHT_INK, true, 700)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(title)
	if building.perk_title != "":
		var perk := UiTheme.label("✦ " + building.perk_title, Fonts.TINY, Palette.GOLD_TRIM, false, 700)
		perk.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		column.add_child(perk)
	if restored:
		column.add_child(Chip.new("Restored", "check", Palette.FOREST, Palette.INK_ON_DARK, Fonts.TINY - 2))
	elif is_next:
		column.add_child(Chip.new("%d / %d" % [solved, needed], "sprout", Palette.LEAF, Palette.INK_ON_DARK, Fonts.TINY))
	else:
		column.add_child(Chip.new("Later", "lock", Color(1, 1, 1, 0.06), Palette.NIGHT_SOFT, Fonts.TINY - 2))
	for child in column.get_children():
		if child is Chip:
			child.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
