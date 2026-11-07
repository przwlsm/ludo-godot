class_name Symbol
extends Label
## One Material Symbols icon (the design's icon set), drawn from the subset
## font in assets/fonts: outlined, or filled with `filled`. `glow` adds the
## design's drop-shadow glow in the icon's own colour.

const FONT_PATH := "res://assets/fonts/MaterialSymbols.ttf"

static var _fonts := {}


func _init(icon: String, size := 44.0, color := Palette.ON_SURFACE, filled := false, glow := 0.0) -> void:
	text = glyph(icon)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_theme_font_override("font", font(filled))
	add_theme_font_size_override("font_size", int(size))
	add_theme_color_override("font_color", color)
	add_theme_constant_override("line_spacing", 0)
	custom_minimum_size = Vector2(size, size)
	if glow > 0.0:
		add_theme_color_override("font_shadow_color", Color(color, 0.7))
		add_theme_constant_override("shadow_outline_size", int(glow))
		add_theme_constant_override("shadow_offset_x", 0)
		add_theme_constant_override("shadow_offset_y", 0)


func set_color(color: Color) -> void:
	add_theme_color_override("font_color", color)


## The character for an icon name ("casino", "emoji_events", ...).
static func glyph(icon: String) -> String:
	assert(SymbolCodes.CODES.has(icon), "Icon not in the subset: %s" % icon)
	return char(SymbolCodes.CODES.get(icon, 0x3f))


## The icon font, outlined or filled (the font's FILL axis).
static func font(filled := false) -> Font:
	if _fonts.has(filled):
		return _fonts[filled]
	var variation := FontVariation.new()
	variation.base_font = load(FONT_PATH)
	var text_server := TextServerManager.get_primary_interface()
	variation.variation_opentype = {text_server.name_to_tag("FILL"): 1 if filled else 0, text_server.name_to_tag("wght"): 400}
	_fonts[filled] = variation
	return variation


## Draws an icon centred at `center` on any canvas item.
static func paint(ci: CanvasItem, icon: String, center: Vector2, size: float, color: Color, filled := false) -> void:
	var f := font(filled)
	var g := glyph(icon)
	var s := f.get_string_size(g, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size))
	ci.draw_string(f, center + Vector2(-s.x / 2.0, f.get_ascent(int(size)) - s.y / 2.0), g, HORIZONTAL_ALIGNMENT_LEFT, -1, int(size), color)
