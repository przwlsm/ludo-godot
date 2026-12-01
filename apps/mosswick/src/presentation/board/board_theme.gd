class_name BoardTheme
extends RefCounted
## The colours and shape of a board (spec §11.1), read from a theme JSON made
## with docs/art/board-styles/board-designer.html. Shades for lips and shine
## are worked out from the base colours. Every value is checked: a bad file
## falls back to Ocean Splash values rather than breaking the board. Optional
## switches drop the label badge and the tray feet and set the tile shine, so
## a flat style like Pebble Path is data too.

const REGION_COUNT := 10

var name := "Ocean Splash"
var label := "SEA GLASS POOL"
var tray := Color("#2B8A94")
var tray_dark := Color("#1B5C63")
var pool := Color("#BFE0E5")
var badge := Color("#16505A")
var badge_text := Color("#FFFFFF")
var mark := Color("#FFFFFF")
var regions: Array[Color] = []
## Fractions of a cell.
var round := 0.3
var gap := 0.1
var depth := 0.11
var auto_dark_mark := true
## Optional: the label badge on the tray, the tray's feet, and the tile shine (0-0.6).
var show_label := true
var feet := true
var shine := 0.26
## Flat: a plain tray with a thin edge and a plain pool, no 3D rim or shadow.
var flat := false
## How much darker a tile's lip is than its face (0-0.6).
var lip_shade := 0.28
## Joined: each region is one shape (no gaps) with ink outlines between
## regions, faint lines inside them, and an inked frame (Storybook Paper).
var joined := false
var line := Color("#6B4A35")
## Outline width as a share of a cell, the faint inner-line opacity, and how
## strongly region colour covers the paper (a watercolour wash below 1).
var line_width := 0.065
var thin_alpha := 0.16
var region_alpha := 1.0
## Premium look: "gem" draws glossy jewel tiles with gold borders between
## regions and glowing leaves; "" is the usual tile or joined style.
var style := ""
## The living backdrop behind the puzzle ("forest"), or "" for none.
var scene := ""
## A gem board's frame: "" is the plain stone frame, "ornate" the carved
## Firefly Forest frame with runes, moss and ferns.
var frame := ""
## A line about the theme for the Market shelf.
var detail := ""
## The purchase that unlocks this theme, or "" when it is free.
var product := ""
## The gold of a gem board's frame and region borders.
var trim := Color("#E2B65A")
## Painted Skin: pictures that dress the theme (see SKIN_PARTS), each a
## res://assets/theme/ path, and where the board sits in the painted frame.
var skin := {}
## The painted frame's empty middle, as fractions of the frame picture.
var frame_hole := Rect2(0.14, 0.16, 0.72, 0.72)

## The pictures a Painted Skin may bring: the backdrop, the board frame, one
## white glass tile (coloured per region), a round button, a card panel and
## the owl's portrait.
const SKIN_PARTS := ["background", "frame", "tile", "button", "panel", "owl"]
const SKIN_FOLDER := "res://assets/theme/"
## Where the painting has lights, so they can breathe and glint: per picture
## ("frame", "background"), [[Vector2 spot, radius, Color]] and glint spots,
## all fractions of that picture.
const LIT_PICTURES := ["frame", "background"]
const MAX_SPOTS := 40
var lights := {"frame": [], "background": []}
var glints := {"frame": PackedVector2Array(), "background": PackedVector2Array()}
var _skin_cache := {}


## Ocean Splash built into the code, used when no theme file loads.
static func fallback() -> BoardTheme:
	var theme := BoardTheme.new()
	for hex: String in ["#2EC4B6", "#4CAF7D", "#FF9478", "#0EA5E9", "#2C4A7C", "#FFD3B6", "#A9D6DC", "#D4F3F4", "#A99BE8", "#F7B267"]:
		theme.regions.append(Color(hex))
	return theme


## The theme in `data`, or null when it lacks ten usable region colours.
static func from_dict(data: Dictionary) -> BoardTheme:
	var theme := BoardTheme.new()
	theme.name = SafeRead.text(data, "name", "", 40)
	theme.label = SafeRead.text(data, "label", theme.label, 24).to_upper()
	theme.tray = SafeRead.color(data, "tray", theme.tray)
	theme.tray_dark = SafeRead.color(data, "trayDark", theme.tray_dark)
	theme.pool = SafeRead.color(data, "pool", theme.pool)
	theme.badge = SafeRead.color(data, "badge", theme.badge)
	theme.badge_text = SafeRead.color(data, "badgeText", theme.badge_text)
	theme.mark = SafeRead.color(data, "mark", theme.mark)
	theme.round = SafeRead.float_in(data, "round", theme.round, 0.0, 0.5)
	theme.gap = SafeRead.float_in(data, "gap", theme.gap, 0.0, 0.3)
	theme.depth = SafeRead.float_in(data, "depth", theme.depth, 0.0, 0.3)
	theme.auto_dark_mark = SafeRead.bool_of(data, "autoDarkMark", theme.auto_dark_mark)
	theme.show_label = SafeRead.bool_of(data, "showLabel", theme.show_label)
	theme.feet = SafeRead.bool_of(data, "feet", theme.feet)
	theme.shine = SafeRead.float_in(data, "shine", theme.shine, 0.0, 0.6)
	theme.flat = SafeRead.bool_of(data, "flat", theme.flat)
	theme.lip_shade = SafeRead.float_in(data, "lipShade", theme.lip_shade, 0.0, 0.6)
	theme.joined = SafeRead.bool_of(data, "joined", theme.joined)
	theme.line = SafeRead.color(data, "line", theme.line)
	theme.line_width = SafeRead.float_in(data, "lineWidth", theme.line_width, 0.01, 0.2)
	theme.thin_alpha = SafeRead.float_in(data, "thinAlpha", theme.thin_alpha, 0.0, 1.0)
	theme.region_alpha = SafeRead.float_in(data, "regionAlpha", theme.region_alpha, 0.3, 1.0)
	theme.style = SafeRead.one_of(data, "style", ["", "gem"], "")
	theme.scene = SafeRead.one_of(data, "scene", ["", "forest"], "")
	theme.detail = SafeRead.text(data, "detail", "", 160)
	theme.frame = SafeRead.one_of(data, "frame", ["", "ornate"], "")
	theme.product = SafeRead.text(data, "product", "", 40)
	theme.trim = SafeRead.color(data, "trim", theme.trim)
	theme._read_skin(data.get("skin"))
	var list: Variant = data.get("regions")
	if list is Array:
		for value: Variant in list.slice(0, REGION_COUNT):
			if value is String and Color.html_is_valid(value):
				theme.regions.append(Color.html(value))
	if theme.name == "" or theme.regions.size() < REGION_COUNT:
		return null
	return theme


## Only listed parts, only pictures inside the theme art folder.
func _read_skin(value: Variant) -> void:
	if not value is Dictionary:
		return
	for part: String in SKIN_PARTS:
		var path := SafeRead.text(value, part, "", 120)
		if path.begins_with(SKIN_FOLDER) and path.ends_with(".png") and not path.contains(".."):
			skin[part] = path
	var lit: Variant = value.get("lights")
	var flashes: Variant = value.get("glints")
	for picture: String in LIT_PICTURES:
		if lit is Dictionary and lit.get(picture) is Array:
			lights[picture] = _read_lights(lit[picture])
		if flashes is Dictionary and flashes.get(picture) is Array:
			glints[picture] = _read_spots(flashes[picture])
	var hole: Variant = value.get("frameHole")
	if hole is Array and hole.size() == 4 and hole.all(func(v: Variant) -> bool: return (v is float or v is int) and v >= 0.0 and v <= 1.0):
		if hole[0] + hole[2] <= 1.0 and hole[1] + hole[3] <= 1.0 and hole[2] > 0.3 and hole[3] > 0.3:
			frame_hole = Rect2(hole[0], hole[1], hole[2], hole[3])


## [[x, y, radius, "#colour"], ...]: spots inside the picture, a small radius.
static func _read_lights(list: Array) -> Array:
	var out := []
	for entry: Variant in list.slice(0, MAX_SPOTS):
		if not (entry is Array and entry.size() == 4):
			continue
		var radius: Variant = entry[2]
		var colour: Variant = entry[3]
		if _is_fraction(entry[0]) and _is_fraction(entry[1]) and _is_fraction(radius) and radius > 0.0 and radius <= 0.3 \
				and colour is String and Color.html_is_valid(colour):
			out.append([Vector2(entry[0], entry[1]), float(radius), Color.html(colour)])
	return out


static func _read_spots(list: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for entry: Variant in list.slice(0, MAX_SPOTS):
		if entry is Array and entry.size() == 2 and _is_fraction(entry[0]) and _is_fraction(entry[1]):
			out.append(Vector2(entry[0], entry[1]))
	return out


static func _is_fraction(value: Variant) -> bool:
	return (value is float or value is int) and value >= 0.0 and value <= 1.0


## A painted part, or null when the theme has none (or it won't load).
func skin_texture(part: String) -> Texture2D:
	if not skin.has(part):
		return null
	if not _skin_cache.has(part):
		var loaded: Variant = load(skin[part]) if ResourceLoader.exists(skin[part]) else null
		_skin_cache[part] = loaded if loaded is Texture2D else null
	return _skin_cache[part]


## True for the glossy jewel look.
func is_gem() -> bool:
	return style == "gem"


## True when the theme brings its own dark living backdrop (the night look).
func is_night() -> bool:
	return scene != ""


func is_ornate() -> bool:
	return is_gem() and frame == "ornate"


## The leaf colour on a tile: a darker shade of light tiles when asked. On
## gem tiles a leaf is a deep shade of its own jewel (it glows from behind).
func mark_on(tile: Color) -> Color:
	if is_gem():
		return Color(tile.darkened(0.45), 0.95)
	if auto_dark_mark and tile.get_luminance() > 0.72:
		return tile.darkened(0.42)
	return mark


## One colour per region, chosen so touching regions get the most different
## colours (spec §11.1). Same puzzle, same colours.
func colours_for(puzzle: Puzzle) -> Array[Color]:
	var touching := _touching(puzzle)
	var order := range(puzzle.size)
	order.sort_custom(func(a: int, b: int) -> bool: return touching[a].size() > touching[b].size() or (touching[a].size() == touching[b].size() and a < b))
	var chosen := {}  # region -> colour index
	var used := {}
	for region: int in order:
		var best := -1
		var best_score := -1.0
		for i in regions.size():
			if used.has(i):
				continue
			var score := 10.0
			for other: int in touching[region]:
				if chosen.has(other):
					score = minf(score, _distance(regions[i], regions[chosen[other]]))
			if score > best_score:
				best_score = score
				best = i
		chosen[region] = best
		used[best] = true
	var out: Array[Color] = []
	for region in puzzle.size:
		out.append(regions[chosen[region]])
	return out


func _touching(puzzle: Puzzle) -> Array:
	var sets := []
	for region in puzzle.size:
		sets.append({})
	var n := puzzle.size
	for cell in puzzle.cell_count():
		if not puzzle.is_on(cell):
			continue  # outside a shaped board: no region
		var region := puzzle.region_of(cell)
		var right := cell + 1
		var down := cell + n
		if cell % n < n - 1 and puzzle.is_on(right) and puzzle.region_of(right) != region:
			sets[region][puzzle.region_of(right)] = true
			sets[puzzle.region_of(right)][region] = true
		if down < puzzle.cell_count() and puzzle.is_on(down) and puzzle.region_of(down) != region:
			sets[region][puzzle.region_of(down)] = true
			sets[puzzle.region_of(down)][region] = true
	return sets.map(func(s: Dictionary) -> Array: return s.keys())


func _distance(a: Color, b: Color) -> float:
	# Weighted RGB distance: close enough to how different colours look.
	var dr := a.r - b.r
	var dg := a.g - b.g
	var db := a.b - b.b
	return sqrt(2.0 * dr * dr + 4.0 * dg * dg + 3.0 * db * db)
