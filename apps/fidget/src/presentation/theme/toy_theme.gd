class_name ToyTheme
extends RefCounted
## The quiet look of everything that isn't the toy.

const TEXT := Color("ece6de")
const FAINT := Color("a79f97")
const PANEL := Color("1b191bf2")
const LINE := Color("ffffff1f")
const WARM := Color("ff9a4d")


static func build() -> Theme:
	var theme := Theme.new()
	var font := FontVariation.new()
	font.base_font = preload("res://assets/fonts/Outfit.ttf")
	font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 400}
	theme.default_font = font
	theme.default_font_size = 16
	theme.set_color("font_color", "Label", TEXT)
	theme.set_stylebox("panel", "PanelContainer", box(PANEL, 24, 20))
	for state: String in ["normal", "hover", "pressed", "focus"]:
		theme.set_stylebox(state, "Button", box(Color(1, 1, 1, 0.16 if state == "pressed" else 0.08), 22, 12))
		theme.set_color("font_%scolor" % ("" if state == "normal" else state + "_"), "Button", TEXT)
	theme.set_stylebox("slider", "HSlider", _line(Color("ffffff2e")))
	theme.set_stylebox("grabber_area", "HSlider", _line(WARM))
	theme.set_stylebox("grabber_area_highlight", "HSlider", _line(WARM))
	var knob := _disc(26)
	for state: String in ["grabber", "grabber_highlight", "grabber_disabled"]:
		theme.set_icon(state, "HSlider", knob)
	return theme


static func box(colour: Color, corner: int, inside: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = colour
	style.set_corner_radius_all(corner)
	style.set_content_margin_all(inside)
	return style


static func _line(colour: Color) -> StyleBoxFlat:
	var style := box(colour, 3, 0)
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	return style


static func _disc(wide: int) -> Texture2D:
	var image := Image.create_empty(wide * 3, wide * 3, false, Image.FORMAT_RGBA8)
	var middle := Vector2.ONE * wide * 1.5
	for y in wide * 3:
		for x in wide * 3:
			var inside := clampf(wide * 1.5 - 1.0 - middle.distance_to(Vector2(x + 0.5, y + 0.5)), 0.0, 1.0)
			image.set_pixel(x, y, Color(TEXT, inside))
	var texture := ImageTexture.create_from_image(image)
	texture.set_size_override(Vector2i(wide, wide))
	return texture
