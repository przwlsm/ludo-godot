class_name DistrictCard
extends Button
## One district on the Village screen (Figma "Mosswick Districts" row): its
## painting, name and progress, or a lock and "Coming soon" if not open yet.

const CARD_SIZE := Vector2(330, 360)

var info: DistrictInfo
var is_open := false


## `locked_note` replaces the tagline while closed ("Restore The Old Telescope").
func _init(p_info: DistrictInfo, solved: int, total: int, locked_note := "") -> void:
	info = p_info
	is_open = info.pool != "" and total > 0
	focus_mode = Control.FOCUS_ACCESSIBILITY
	accessibility_name = info.name
	accessibility_description = "%d of %d solved" % [solved, total] if is_open else (locked_note if locked_note != "" else "Coming soon")
	custom_minimum_size = CARD_SIZE
	var style := Card.cream(16)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, style)
	pressed.connect(UiFeedback.tap)
	resized.connect(func() -> void: pivot_offset = size / 2.0)
	var column := VBoxContainer.new()
	column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "top", "right", "bottom"]:
		column.set("offset_" + side, 16.0 if side in ["left", "top"] else -16.0)
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(0, 196)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(frame)
	var picture := RoundedPicture.new(RoundedPicture.load_texture(info.art), Palette.RADIUS_SMALL, 0.0 if is_open else 0.55)
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(picture)
	var badge := _badge(solved, total)
	badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	badge.offset_top = 12
	badge.offset_right = -12
	frame.add_child(badge)
	var title := UiTheme.label(info.name, Fonts.BODY + 2, Palette.INK, true, 700)
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	column.add_child(title)
	if is_open:
		column.add_child(UiTheme.label("%d / %d puzzles solved" % [solved, total], Fonts.TINY, Palette.INK_SOFT, false, 700))
		column.add_child(Meter.new(float(solved) / total, Palette.WOOD, Palette.CARD_LINE, 14))
	else:
		var note := UiTheme.label(locked_note if locked_note != "" else info.tagline, Fonts.TINY, Palette.ACCENT if locked_note != "" else Palette.INK_FAINT, false, 700)
		note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		column.add_child(note)


func _badge(solved: int, total: int) -> Chip:
	if not is_open:
		return Chip.new("Soon", "lock", Palette.CARD, Palette.INK_SOFT, Fonts.TINY)
	if solved >= total:
		return Chip.new("Complete", "check", Palette.FOREST, Palette.INK_ON_DARK, Fonts.TINY)
	return Chip.new("Open", "sprout", Palette.CARD, Palette.FOREST, Fonts.TINY)
