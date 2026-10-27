class_name UiTheme
## Builds the app-wide Theme in code so every screen shares the Royal Road look:
## titles and button labels in Lilita One, a chunky game face, and everything
## else in Nunito (regular to black) for easy reading, on a fixed type scale; soft rounded cards; and buttons that stand on
## a slim lip and press down (primary gold, secondary brand green, light white,
## ghost glass for emerald screens, outline, success, danger, quiet, selected,
## and round icon buttons). Colours come from Palette, so the same
## code draws Day and Night. Sizes are viewport pixels on a 720-wide layout.

const FONT_PATH := "res://assets/fonts/Nunito.ttf"
const GAME_FONT_PATH := "res://assets/fonts/LilitaOne.ttf"
## The lip a chunky button stands on, and how far it sinks when pressed.
const BUTTON_LIP := 4.0
const PRESSED_LIP := 1.0

## Corner radii: cards, buttons, chips.
const RADIUS := 24
const RADIUS_SMALL := 16
const PILL := 999
## Height of the lip under cards (flat by default, like the mockups).
const CARD_LIP := 0

## Type scale.
const DISPLAY := 56
const HEADLINE := 42
const TITLE := 34
const BODY := 28
const LABEL := 25
const CAPTION := 22

## Button colour sets: fill, lip, text, border. Read when a button is built, so
## they follow the current scheme.
static func buttons() -> Dictionary:
	return {
		"primary": [Palette.GOLD, Palette.GOLD_DEEP, Palette.ON_GOLD, Color.TRANSPARENT],
		"success": [Palette.GREEN_FILL, Palette.GREEN_LIP, Palette.ON_COLOR, Color.TRANSPARENT],
		"secondary": [Palette.BRAND, Palette.BRAND_DEEP, Palette.ON_COLOR, Color.TRANSPARENT],
		"light": [Color.WHITE, Color("#d9d4c8"), Color("#1f2a23"), Color.TRANSPARENT],
		"ghost": [Color(1, 1, 1, 0.04), Color(0, 0, 0, 0.2), Palette.EMERALD_TEXT, Color(1, 1, 1, 0.16)],
		"icon": [Palette.SURFACE, Palette.LIP, Palette.TEXT, Palette.BORDER],
		"accent": [Color.TRANSPARENT, Color.TRANSPARENT, Palette.GOLD_TEXT, Palette.GOLD],
		"selected": [Palette.GOLD, Palette.GOLD_DEEP, Palette.ON_GOLD, Color.TRANSPARENT],
		"outline": [Palette.SURFACE, Palette.LIP, Palette.TEXT, Palette.BORDER],
		"danger": [Palette.DANGER, Color("#8e3430"), Palette.ON_COLOR, Color.TRANSPARENT],
		"quiet": [Palette.SURFACE_HIGH, Palette.LIP, Palette.SUBTLE, Color.TRANSPARENT],
	}

const SURFACE_SHADER := preload("res://src/presentation/shaders/surface.gdshader")

static var _fonts := {}


## A rank's face: [top, bottom, edge, lip, rim light, gloss]: a soft gradient
## face on a slim darker lip, with a thin line where a rank has an edge.
static func face_colors(kind: String) -> Array:
	var none := Color(1, 1, 1, 0)
	match kind:
		"primary", "selected":
			return [Color("#f4cf6c"), Color("#e8b94c"), none, Color("#b88a26"), Color(1, 1, 1, 0.45), 0.08]
		"success":
			return [Color("#4cbb76"), Color("#34a05e"), none, Color("#22703f"), Color(1, 1, 1, 0.3), 0.05]
		"secondary":
			return [Color("#3a6b4f"), Color("#2c5640"), none, Color("#18342a"), Color(1, 1, 1, 0.2), 0.04]
		"light":
			return [Color("#ffffff"), Color("#f6f3ec"), none, Color("#d6d0c3"), Color(1, 1, 1, 0.9), 0.0]
		"ghost":
			return [Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.03), Color(1, 1, 1, 0.16), Color(0, 0, 0, 0.18), none, 0.0]
		"icon", "outline":
			return [Palette.SURFACE, Palette.SURFACE, Palette.BORDER, Palette.LIP, none, 0.0]
		"accent":
			return [none, none, Palette.GOLD, none, none, 0.0]
		"danger":
			return [Color("#d2605a"), Color("#c04d47"), none, Color("#8e3430"), Color(1, 1, 1, 0.25), 0.04]
		"quiet":
			return [Palette.SURFACE_HIGH, Palette.SURFACE_HIGH, none, Palette.LIP, none, 0.0]
		"card":
			return [Palette.SURFACE, Palette.SURFACE, none, Palette.LIP, none, 0.0]
	return [Palette.SURFACE, Palette.SURFACE, Palette.BORDER, Palette.LIP, none, 0.0]


## A ShaderMaterial for a metal face in these colours (see face_colors).
static func face_material(colors: Array, radius := float(RADIUS), lip := 6.0, edge := 1.5) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SURFACE_SHADER
	paint_face(m, colors, radius, lip, edge)
	return m


## `edge` is the width of the line around the face (the gold rim of a card).
static func paint_face(m: ShaderMaterial, colors: Array, radius: float, lip: float, edge := 1.5) -> void:
	m.set_shader_parameter("edge_width", edge)
	m.set_shader_parameter("top_color", colors[0])
	m.set_shader_parameter("bottom_color", colors[1])
	m.set_shader_parameter("edge_color", colors[2])
	m.set_shader_parameter("lip_color", colors[3])
	m.set_shader_parameter("rim_color", colors[4])
	m.set_shader_parameter("gloss", colors[5])
	m.set_shader_parameter("radius", radius)
	m.set_shader_parameter("lip", lip)


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = font(600)
	theme.default_font_size = BODY
	theme.set_color("font_color", "Label", Palette.TEXT)
	theme.set_stylebox("panel", "PanelContainer", card())
	theme.set_stylebox("panel", "Panel", card())
	for state in ["normal", "hover", "focus", "disabled", "pressed"]:
		theme.set_stylebox(state, "Button", StyleBoxEmpty.new())
	theme.set_color("font_color", "Button", Palette.TEXT)
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = Palette.BORDER
	grabber.set_corner_radius_all(6)
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		theme.set_stylebox(state, "VScrollBar", grabber)
	theme.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	return theme


## The interface face (Nunito) at a weight, 400 regular to 900 black.
static func font(weight := 600) -> Font:
	return _variation(FONT_PATH, weight)


## The game face for titles and buttons (Lilita One, which has one weight).
static func display_font(_weight := 800) -> Font:
	if not _fonts.has("display"):
		_fonts.display = load(GAME_FONT_PATH)
	return _fonts.display


static func _variation(path: String, weight: int) -> Font:
	var key := "%s:%d" % [path, weight]
	if _fonts.has(key):
		return _fonts[key]
	var variation := FontVariation.new()
	variation.base_font = load(path)
	var text_server := TextServerManager.get_primary_interface()
	variation.variation_opentype = {text_server.name_to_tag("wght"): weight}
	_fonts[key] = variation
	return variation


## A card: the surface colour with a hairline border and a soft shadow. Give
## `lip` for a chunky tile standing on a darker edge.
static func card(color := Palette.SURFACE, radius := RADIUS, shadow := 8, border := Palette.LINE, lip := CARD_LIP) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.corner_detail = 12
	box.anti_aliasing = true
	box.set_content_margin_all(24)
	if border.a > 0.0:
		box.set_border_width_all(2)
		box.border_color = border
	if lip > 0:
		box.border_width_bottom = lip
		box.border_color = border if border.a > 0.0 else (Palette.LIP if color == Palette.SURFACE else color.darkened(0.28))
		box.content_margin_bottom = 24 + lip
	if shadow > 0:
		box.shadow_color = Palette.SHADOW
		box.shadow_size = shadow
		box.shadow_offset = Vector2(0, shadow * 0.5)
	return box


## Button faces for `kind` (see BUTTONS). The thick lip shrinks when pressed,
## so the button sinks under the finger.
static func button_box(kind: String, pressed := false, radius := RADIUS) -> StyleBoxFlat:
	var all := buttons()
	var colors: Array = all.get(kind, all.outline)
	var box := StyleBoxFlat.new()
	box.bg_color = colors[0]
	box.set_corner_radius_all(radius)
	box.corner_detail = 12
	box.anti_aliasing = true
	var border: Color = colors[3]
	if border.a > 0.0:
		box.set_border_width_all(2)
	box.border_color = border if border.a > 0.0 else colors[1]
	var lip := 2 if pressed else 6
	box.border_width_bottom = lip
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.content_margin_top = 10 + (6 - lip)
	box.content_margin_bottom = 10
	box.shadow_color = Palette.SHADOW
	box.shadow_size = 2 if pressed else 6
	box.shadow_offset = Vector2(0, 2 if pressed else 3)
	return box


static func text_color(kind: String) -> Color:
	var all := buttons()
	return all.get(kind, all.outline)[2]


static func label(text: String, size := BODY, color := Palette.TEXT, weight := 600) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if weight != 600:
		l.add_theme_font_override("font", font(weight))
	return l


## Bold text straight on the page.
static func page_label(text: String, size := BODY, weight := 800, color := Palette.ON_PAGE) -> Label:
	return label(text, size, color, weight)


## A title in the display weight.
static func display_label(text: String, size := TITLE, color := Palette.TEXT, weight := 800) -> Label:
	var l := label(text, size, color, 600)
	l.add_theme_font_override("font", display_font(weight))
	return l


## Small capitals with wider letter spacing, for section headers.
static func caps_font() -> Font:
	if _fonts.has("caps"):
		return _fonts.caps
	var spaced := (font(800) as FontVariation).duplicate() as FontVariation
	spaced.spacing_glyph = 2
	_fonts.caps = spaced
	return spaced
