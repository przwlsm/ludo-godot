class_name WoodBanner
extends PanelContainer
## The wooden chapter plate (Figma "Lantern Garden"): the chapter's name in
## cream between small arrows, "DISTRICT PROGRESS" with the solved count in
## green, a green meter with a bright knob, and a gold medallion with the
## chapter's gift on the right. Taps go out as signals.

signal previous
signal next

const PLANK := Color("#8A4E2B")
const PLANK_DARK := Color("#5A2F17")
const TEXT := Color("#FFF1E0")
const COUNT := Color("#9BE08C")


func _init(title: String, solved: int, total: int, gift: String, can_previous: bool, can_next: bool) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = PLANK
	box.set_corner_radius_all(36)
	box.corner_detail = 12
	box.anti_aliasing = true
	box.set_border_width_all(4)
	box.border_width_bottom = 12
	box.border_color = PLANK_DARK
	box.shadow_color = Color(0.15, 0.06, 0.02, 0.35)
	box.shadow_size = 18
	box.shadow_offset = Vector2(0, 10)
	box.content_margin_left = 22
	box.content_margin_right = 18
	box.content_margin_top = 16
	box.content_margin_bottom = 16
	add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	row.add_child(column)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	column.add_child(top)
	top.add_child(_arrow("back", "Previous chapter", can_previous, previous))
	var heading := UiTheme.label(title, Fonts.BODY + 2 if title.length() > 22 else Fonts.BODY + 4, TEXT, true, 700)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiTheme.outline(heading, Color(PLANK_DARK, 0.6), 4)
	top.add_child(heading)
	top.add_child(_arrow("arrow", "Next chapter", can_next, next))
	var stats := HBoxContainer.new()
	var label := UiTheme.label("DISTRICT PROGRESS", Fonts.TINY - 3, Color(TEXT, 0.9), false, 800)
	label.add_theme_font_override("font", Fonts.caps(800, 2))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats.add_child(label)
	stats.add_child(UiTheme.label("%d / %d" % [solved, total], Fonts.SMALL, COUNT, false, 800))
	column.add_child(stats)
	column.add_child(GreenMeter.new(float(solved) / maxf(1.0, total)))
	row.add_child(_medallion(gift))


func _arrow(icon: String, spoken: String, usable: bool, tapped: Signal) -> RoundButton:
	var button := RoundButton.new(icon, Tones.WOOD, 48, "", spoken)
	button.icon_scale = 0.75
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.disabled = not usable
	button.modulate.a = 1.0 if usable else 0.0
	button.pressed.connect(func() -> void: tapped.emit())
	return button


## A gold-ringed medallion with an acorn and the chapter's gift under it.
func _medallion(gift: String) -> Control:
	var holder := VBoxContainer.new()
	holder.add_theme_constant_override("separation", 2)
	holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var disc := Control.new()
	disc.custom_minimum_size = Vector2(92, 92)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc.draw.connect(func() -> void:
		var c := disc.size / 2.0
		Smooth.circle(disc, c + Vector2(0, 4), 44, Color(0, 0, 0, 0.25))
		Smooth.circle(disc, c, 44, StarRow.GOLD)
		Smooth.circle(disc, c, 35, PLANK_DARK)
		Glyph.draw(disc, "acorn", Rect2(c - Vector2(22, 22), Vector2(44, 44)), StarRow.GOLD)
		var spark := c + Vector2(32, -32)
		Smooth.circle(disc, spark, 15, Color("#FFF1E0"))
		Smooth.polygon(disc, Smooth.star(spark, 11.0, 0.4), StarRow.GOLD_DARK))
	holder.add_child(disc)
	var caption := UiTheme.label(gift, Fonts.TINY - 4, Color(TEXT, 0.85), false, 800)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	holder.add_child(caption)
	return holder


## A green meter in a dark groove, with a bright knob at its end.
class GreenMeter:
	extends Control

	var _ratio := 0.0

	func _init(ratio: float) -> void:
		_ratio = clampf(ratio, 0.0, 1.0)
		custom_minimum_size = Vector2(0, 30)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var r := size.y / 2.0
		Smooth.rounded_rect(self, Rect2(Vector2.ZERO, size), r, Color("#3A1F10"))
		if _ratio <= 0.0:
			return
		var w := lerpf(size.y, size.x, _ratio)
		Smooth.rounded_rect(self, Rect2(Vector2(2, 2), Vector2(w - 4, size.y - 4)), r - 2, Palette.LEAF_DARK)
		Smooth.rounded_rect(self, Rect2(Vector2(w * 0.3, 2), Vector2(w * 0.7 - 2, size.y - 4)), r - 2, Color("#86C77A"))
		Smooth.rounded_rect(self, Rect2(Vector2(r, size.y * 0.2), Vector2(maxf(0.0, w - r * 2.0), size.y * 0.2)), size.y * 0.1, Color(1, 1, 1, 0.35))
		Smooth.circle(self, Vector2(w - r, r), r * 0.55, Color.WHITE)
