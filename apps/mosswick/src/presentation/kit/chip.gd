class_name Chip
extends PanelContainer
## A small rounded capsule with an optional icon: "DAWN · CHAPTER 1",
## "Level 37 · Courtyard Fountain", "Complete". Data in, nothing out.

var _label: Label


func _init(text: String, icon := "", background := Palette.CARD_PEACH, color := Palette.ACCENT, font_size := Fonts.TINY, caps := false) -> void:
	add_theme_stylebox_override("panel", Card.pill(background, font_size * 0.9, font_size * 0.32))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(font_size * 0.4))
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	if icon != "":
		row.add_child(IconView.new(icon, color, font_size * 1.15))
	_label = UiTheme.label(text.to_upper() if caps else text, font_size, color, false, 800)
	if caps:
		_label.add_theme_font_override("font", Fonts.caps(800, 2))
	row.add_child(_label)


func set_text(text: String) -> void:
	_label.text = text
