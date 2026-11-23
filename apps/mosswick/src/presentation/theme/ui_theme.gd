class_name UiTheme
## The Godot Theme for every screen: Nunito text in ink brown on cream.


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = Fonts.body()
	theme.default_font_size = Fonts.BODY
	theme.set_color("font_color", "Label", Palette.INK)
	theme.set_constant("line_spacing", "Label", 2)
	return theme


## A label in the kit's type scale.
static func label(text: String, size := Fonts.BODY, color := Palette.INK, display := false, weight := -1) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	var font := Fonts.display(weight if weight > 0 else 600) if display else Fonts.body(weight if weight > 0 else 500)
	label.add_theme_font_override("font", font)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


## Text on a coloured button or ribbon: white with a soft dark outline.
static func outline(label: Label, color: Color, size := 6) -> Label:
	label.add_theme_color_override("font_outline_color", color)
	label.add_theme_constant_override("outline_size", size)
	return label
