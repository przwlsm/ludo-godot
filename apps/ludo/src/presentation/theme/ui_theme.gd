class_name UiTheme
## Builds the app-wide Theme in code so every screen shares the Royal Ludo
## Champions design: Sora for headlines, labels and numbers, Outfit for body
## text, on the design's type scale; flat surface cards with soft dark shadows;
## juicy 3D buttons on a darker shelf they press down onto (primary gold, play
## vermilion, secondary electric blue, light bright-surface, icon and outline
## translucent surface, quiet, ghost, success, danger, selected). Colours come
## from Palette. Sizes are viewport pixels on a 720-wide layout: one CSS pixel
## of the design is CSS_PX viewport pixels.

const FONT_PATH := "res://assets/fonts/Outfit.ttf"
const DISPLAY_PATH := "res://assets/fonts/Sora.ttf"
## One CSS pixel of the design (a 390-wide phone) in viewport pixels.
const CSS_PX := 1.85
## No outlines around cards; the faint top line of light is the rim.
const INK_EDGE := 0.0
const HARD_LIP := 0.0
## The shelf a button stands on (6 CSS px), and how far it sinks when pressed.
const BUTTON_LIP := 10.0
const PRESSED_LIP := 3.0
## A faint light edge, for the few things that still want one.
const GLASS_EDGE := Color(1, 1, 1, 0.08)

## Corner radii from the design: sm 0.5rem, DEFAULT 1rem, lg 2rem, xl 3rem.
const RADIUS_SMALL := 15
const RADIUS := 30
const RADIUS_LG := 59
const RADIUS_XL := 89
const PILL := 999
const CARD_LIP := 0

## The design's type scale (CSS px x CSS_PX).
const HEAD_LG := 44   # headline-lg-mobile, Sora 800
const HEAD_MD := 41   # headline-md, Sora 700
const HEAD_SM := 33   # headline-sm, Sora 700
const TITLE_MD := 33  # title-md, Outfit 600
const BODY_LG := 30   # body-lg, Outfit 500
const BODY_MD := 26   # body-md, Outfit 400
const BODY_SM := 22   # body-sm, Outfit 400
const LABEL_LG := 28  # label-lg, Sora 700
const LABEL_MD := 22  # label-md, Sora 700
const LABEL_SM := 19  # label-sm, Sora 800
## Older names on the same scale.
const DISPLAY := 56
const HEADLINE := HEAD_LG
const TITLE := HEAD_SM
const BODY := BODY_MD
const LABEL := LABEL_MD
const CAPTION := BODY_SM

## Button colour sets: fill, shelf, text, border. Read when a button is built.
static func buttons() -> Dictionary:
	var none := Color.TRANSPARENT
	return {
		"primary": [Palette.SECONDARY_C, Palette.GOLD_SHELF, Palette.ON_SECONDARY_C, none],
		"selected": [Palette.SECONDARY_C, Palette.GOLD_SHELF, Palette.ON_SECONDARY_C, none],
		"play": [Palette.TERTIARY_C, Color("#7a0024"), Palette.ON_TERTIARY_C, none],
		"secondary": [Palette.PRIMARY_C, Color("#0039b4"), Palette.ON_PRIMARY_C, none],
		"success": [Palette.MINT, Palette.GREEN_LIP, Palette.ON_COLOR, none],
		"danger": [Palette.TERTIARY_C, Color("#7a0024"), Palette.ON_TERTIARY_C, none],
		"light": [Palette.BRIGHT, Palette.LOWEST, Palette.ON_SURFACE, none],
		"ghost": [Color(1, 1, 1, 0.04), Color(0, 0, 0, 0.2), Palette.ON_SURFACE, none],
		"icon": [Color(Palette.CONTAINER, 0.6), none, Palette.ON_SURFACE, none],
		"outline": [Color(Palette.CONTAINER, 0.6), none, Palette.ON_SURFACE, none],
		"quiet": [Palette.HIGH, none, Palette.ON_VARIANT, none],
		"accent": [none, none, Palette.GOLD_TEXT, Palette.GOLD],
	}

const SURFACE_SHADER := preload("res://src/presentation/shaders/surface.gdshader")

static var _fonts := {}


## A rank's face: [top, bottom, edge, shelf, rim light, gloss]. Flat colour,
## as in the design, with a faint line of light along the top.
static func face_colors(kind: String) -> Array:
	var none := Color(1, 1, 1, 0)
	match kind:
		"primary", "selected":
			return [Color("#ffc21f"), Palette.SECONDARY_C, none, Palette.GOLD_SHELF, Color(1, 1, 1, 0.35), 0.0]
		"play", "danger":
			return [Color("#e8124f"), Palette.TERTIARY_C, none, Color("#7a0024"), Color(1, 1, 1, 0.25), 0.0]
		"secondary":
			return [Color("#2c67ff"), Palette.PRIMARY_C, none, Color("#0039b4"), Color(1, 1, 1, 0.25), 0.0]
		"success":
			return [Color("#1fc48f"), Palette.MINT, none, Palette.GREEN_LIP, Color(1, 1, 1, 0.25), 0.0]
		"light":
			return [Palette.BRIGHT, Palette.BRIGHT, none, Palette.LOWEST, Color(1, 1, 1, 0.08), 0.0]
		"ghost":
			return [Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.03), none, Color(0, 0, 0, 0.18), none, 0.0]
		"icon", "outline":
			return [Color(Palette.CONTAINER, 0.6), Color(Palette.CONTAINER, 0.6), none, none, none, 0.0]
		"quiet":
			return [Palette.HIGH, Palette.HIGH, none, none, none, 0.0]
		"accent":
			return [none, none, Palette.GOLD, none, none, 0.0]
		"card":
			return [Palette.CONTAINER, Palette.CONTAINER, none, none, Color(1, 1, 1, 0.05), 0.0]
	return [Palette.CONTAINER, Palette.CONTAINER, none, none, none, 0.0]


## A ShaderMaterial for a face in these colours (see face_colors).
static func face_material(colors: Array, radius := float(RADIUS), lip := 6.0, edge := 1.5) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SURFACE_SHADER
	paint_face(m, colors, radius, lip, edge)
	return m


## `edge` is the width of the line around the face.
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
	# The design's surfaces are flat: no satin sheen, shading or grain.
	m.set_shader_parameter("sheen", 0.0)
	m.set_shader_parameter("depth", 0.0)
	m.set_shader_parameter("grain", 0.0)


static func build() -> Theme:
	var theme := Theme.new()
	theme.default_font = font(400)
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


## Body text (Outfit) at a weight, 100 to 900.
static func font(weight := 400) -> Font:
	return _variation(FONT_PATH, weight)


## Headlines, labels and numbers (Sora) at a weight, 100 to 800.
static func display_font(weight := 800) -> Font:
	return _variation(DISPLAY_PATH, mini(weight, 800))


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


## A card: a flat surface with a soft dark shadow (the design's shadow-lg).
static func card(color := Palette.SURFACE, radius := RADIUS, shadow := 8, border := Color.TRANSPARENT, lip := CARD_LIP) -> StyleBoxFlat:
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
		box.border_color = border if border.a > 0.0 else color.darkened(0.3)
		box.content_margin_bottom = 24 + lip
	if shadow > 0:
		box.shadow_color = Palette.SHADOW
		box.shadow_size = int(shadow * 2.0)
		box.shadow_offset = Vector2(0, shadow * 0.8)
	return box


## Button padding for `kind`; the face itself is drawn by the shader.
static func button_box(kind: String, pressed := false, radius := RADIUS) -> StyleBoxFlat:
	var all := buttons()
	var colors: Array = all.get(kind, all.outline)
	var box := StyleBoxFlat.new()
	box.bg_color = colors[0]
	box.set_corner_radius_all(radius)
	box.corner_detail = 12
	box.anti_aliasing = true
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.content_margin_top = 10 + (0 if not pressed else 4)
	box.content_margin_bottom = 10
	return box


## A flat panel in `fill` with a soft shadow. `lip` is kept for older callers.
static func ink_box(fill: Color, radius := RADIUS, _lip := 0) -> StyleBoxFlat:
	return card(fill, radius, 10)


static func text_color(kind: String) -> Color:
	var all := buttons()
	return all.get(kind, all.outline)[2]


## Body text in Outfit.
static func label(text: String, size := BODY, color := Palette.TEXT, weight := 400) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if weight != 400:
		l.add_theme_font_override("font", font(weight))
	return l


## Bold text straight on the page.
static func page_label(text: String, size := BODY, weight := 800, color := Palette.ON_PAGE) -> Label:
	return display_label(text, size, color, weight)


## A headline, label or number in Sora.
static func display_label(text: String, size := TITLE, color := Palette.TEXT, weight := 800) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", display_font(weight))
	return l


## Spaced capitals in Sora ExtraBold, for small labels and section headers
## (the design's uppercase tracking-wider labels).
static func caps_font() -> Font:
	if _fonts.has("caps"):
		return _fonts.caps
	var spaced := (display_font(800) as FontVariation).duplicate() as FontVariation
	spaced.spacing_glyph = 2
	_fonts.caps = spaced
	return spaced
