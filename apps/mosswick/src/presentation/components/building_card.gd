class_name BuildingCard
extends Button
## One village building in the Village screen's restore row: the cottage art
## (mossy until restored), its name and either "Restored", its acorn cost, or
## a lock while earlier buildings wait.

const CARD_SIZE := Vector2(250, 300)

var building: Building


func _init(p_building: Building, restored: bool, is_next: bool, affordable: bool) -> void:
	building = p_building
	focus_mode = Control.FOCUS_ACCESSIBILITY
	accessibility_name = building.name
	accessibility_description = "Restored" if restored else ("%d acorns" % building.cost if is_next else "Locked")
	custom_minimum_size = CARD_SIZE
	var style := Card.cream(14)
	if is_next and affordable:
		style.border_color = Palette.LEAF
		style.set_border_width_all(4)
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
	var art := CottageArt.new(Color("#B5653D"), 0.0 if restored else 1.0)
	art.custom_minimum_size = Vector2(0, 150)
	if not restored and not is_next:
		art.modulate = Color(1, 1, 1, 0.55)
	column.add_child(art)
	var title := UiTheme.label(building.name, Fonts.SMALL + 1, Palette.INK, true, 700)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(title)
	if restored:
		column.add_child(Chip.new("Restored", "check", Palette.FOREST, Palette.INK_ON_DARK, Fonts.TINY - 2))
	elif is_next:
		column.add_child(Chip.new(str(building.cost), "acorn", Palette.CARD_PEACH if not affordable else Palette.LEAF.lightened(0.55), Palette.WOOD, Fonts.TINY))
	else:
		column.add_child(Chip.new("Later", "lock", Palette.CARD_WARM, Palette.INK_SOFT, Fonts.TINY - 2))
	for child in column.get_children():
		if child is Chip:
			child.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
