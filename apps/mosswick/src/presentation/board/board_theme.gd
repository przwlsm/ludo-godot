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
	var list: Variant = data.get("regions")
	if list is Array:
		for value: Variant in list.slice(0, REGION_COUNT):
			if value is String and Color.html_is_valid(value):
				theme.regions.append(Color.html(value))
	if theme.name == "" or theme.regions.size() < REGION_COUNT:
		return null
	return theme


## The leaf colour on a tile: a darker shade of light tiles when asked.
func mark_on(tile: Color) -> Color:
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
