class_name Fonts
## Comfortaa for headings, buttons and titles, Nunito for reading text and
## numbers, as in the Figma screens (both SIL OFL, licences next to the files).
## Variable fonts: one file, any weight.

const DISPLAY_PATH := "res://assets/fonts/Comfortaa.ttf"
const BODY_PATH := "res://assets/fonts/Nunito.ttf"

# Sizes at the 720-wide design size (Figma px x 1.85).
const HUGE := 64
const TITLE := 42
const HEADING := 34
const BODY := 28
const SMALL := 24
const TINY := 21

static var _cache := {}


## Comfortaa: 300 (light) to 700 (bold).
static func display(weight := 700) -> Font:
	return _variation(DISPLAY_PATH, clampi(weight, 300, 700), 0)


static func body(weight := 500) -> Font:
	return _variation(BODY_PATH, weight, 0)


## Uppercase labels with wide letter spacing ("OBSERVATORY HILL").
static func caps(weight := 800, spacing := 3) -> Font:
	return _variation(BODY_PATH, weight, spacing)


static func _variation(path: String, weight: int, spacing: int) -> Font:
	var key := "%s:%d:%d" % [path, weight, spacing]
	if _cache.has(key):
		return _cache[key]
	var base: Font = load(path)
	if base == null:
		return ThemeDB.fallback_font
	var variation := FontVariation.new()
	variation.base_font = base
	variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	variation.spacing_glyph = spacing
	_cache[key] = variation
	return variation
