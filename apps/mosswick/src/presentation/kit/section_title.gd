class_name SectionTitle
extends HBoxContainer
## A section heading from the Figma screens: an icon, a Comfortaa title and a
## small uppercase note on the right ("3 / 8 RESTORED", "INSTANT HINTS").

var _note: Label
var _heading: Label


func _init(icon: String, title: String, note := "", icon_color := Palette.FOREST) -> void:
	add_theme_constant_override("separation", 12)
	if icon != "":
		add_child(IconView.new(icon, icon_color, 40))
	var heading := UiTheme.label(title, Fonts.HEADING, Palette.INK, true, 700)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(heading)
	_heading = heading
	_note = UiTheme.label(note.to_upper(), Fonts.TINY, Palette.ACCENT, false, 800)
	_note.add_theme_font_override("font", Fonts.caps(800, 2))
	_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(_note)


func set_note(note: String) -> void:
	_note.text = note.to_upper()


## Light words for a glass (night) panel: cream title, gold note.
func use_night() -> void:
	_heading.add_theme_color_override("font_color", Palette.NIGHT_INK)
	_note.add_theme_color_override("font_color", Palette.GOLD_TRIM)
