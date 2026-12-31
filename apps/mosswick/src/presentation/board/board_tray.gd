class_name BoardTray
## What a board sits in, drawn behind the tiles by BoardView: the molded or
## flat tray with its label badge, the stepped tray of a shaped board, or a
## Painted Skin's frame.


## The usual square tray and its pool. `badge_height` sizes the label badge.
static func draw(ci: CanvasItem, tray: Rect2, pool: Rect2, theme: BoardTheme, badge_height: float) -> void:
	var side := tray.size.x
	var radius := side * 0.075
	if theme.flat:
		Smooth.rounded_rect(ci, tray, radius, theme.tray, 3.0, theme.tray_dark)
		Smooth.rounded_rect(ci, pool, radius * 0.7, theme.pool)
		_badge(ci, tray, theme, badge_height)
		return
	var lip := side * 0.022
	Smooth.rounded_rect(ci, Rect2(tray.position + Vector2(side * 0.01, side * 0.04), tray.size), radius, Color(0, 0, 0, 0.16))
	for fx: float in ([0.18, 0.5, 0.82] if theme.feet else []):
		var foot := Rect2(Vector2(tray.position.x + side * fx - side * 0.06, tray.end.y), Vector2(side * 0.12, side * 0.045))
		Smooth.rounded_rect(ci, foot, side * 0.02, theme.tray_dark.darkened(0.15))
	Smooth.rounded_rect(ci, Rect2(tray.position + Vector2(0, lip), tray.size), radius, theme.tray_dark)
	Smooth.rounded_rect(ci, tray, radius, theme.tray)
	Smooth.rounded_rect(ci, Rect2(tray.position + Vector2(radius, side * 0.012), Vector2(side - radius * 2.0, side * 0.018)), side * 0.01, Color(1, 1, 1, 0.22))
	# The pool reads as recessed: a dark rim on top, the pool colour below it.
	var pool_radius := radius * 0.7
	Smooth.rounded_rect(ci, pool, pool_radius, theme.pool.darkened(0.22))
	Smooth.rounded_rect(ci, Rect2(pool.position + Vector2(0, side * 0.012), pool.size - Vector2(0, side * 0.012)), pool_radius, theme.pool)
	_badge(ci, tray, theme, badge_height)


## A shaped board: the tray and the paper follow the outline. Every cell on
## the board gets a slightly grown rounded square, so together they make a
## soft, stepped outline of the shape. `origin` is the grid's top left corner.
static func draw_shaped(ci: CanvasItem, puzzle: Puzzle, theme: BoardTheme, origin: Vector2, cell_size: float) -> void:
	var margin := cell_size * 0.2
	var radius := cell_size * 0.18
	for layer: Array in [[margin + 3.0, theme.tray_dark], [margin, theme.tray], [cell_size * 0.04, theme.pool]]:
		for cell in puzzle.cell_count():
			if puzzle.is_on(cell):
				var at := origin + Vector2(puzzle.column_of(cell), puzzle.row_of(cell)) * cell_size
				Smooth.rounded_rect(ci, Rect2(at, Vector2(cell_size, cell_size)).grow(layer[0]), radius, layer[1])


## Painted Skin: the painted frame around the board, its empty middle filled
## with the deep pool the tiles sit in. It lives: the painted runes, jewels
## and crystals breathe, crystals glint now and then, and two sparks of light
## run around the gold rim.
static func draw_painted(ci: CanvasItem, tray: Rect2, pool: Rect2, theme: BoardTheme, cell_size: float, time: float) -> void:
	Smooth.rounded_rect(ci, pool.grow(cell_size * 0.06), cell_size * 0.18, theme.pool)
	ci.draw_texture_rect(theme.skin_texture("frame"), tray, false)
	PaintedLife.glows(ci, tray, theme.lights["frame"], time)
	PaintedLife.glints(ci, tray, theme.glints["frame"], time, tray.size.x * 0.022)
	if not UiFeedback.reduced_motion():
		var hole := Rect2(tray.position + theme.frame_hole.position * tray.size, theme.frame_hole.size * tray.size)
		PaintedLife.shimmer(ci, hole.grow(-tray.size.x * 0.006), tray.size.x * 0.035, theme.trim, time, tray.size.x * 0.015)


static func _badge(ci: CanvasItem, tray: Rect2, theme: BoardTheme, height: float) -> void:
	if theme.label == "" or not theme.show_label:
		return
	var font := Fonts.display(700)
	var fs := int(height * 0.5)
	var w := font.get_string_size(theme.label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + height * 1.2
	var rect := Rect2(Vector2(tray.get_center().x - w / 2.0, tray.position.y - height * 0.55), Vector2(w, height))
	Smooth.rounded_rect(ci, Rect2(rect.position + Vector2(0, 5), rect.size), height / 2.0, theme.badge.darkened(0.3))
	Smooth.rounded_rect(ci, rect, height / 2.0, theme.badge, 3.0, Color(1, 1, 1, 0.35))
	ci.draw_string(font, Vector2(rect.position.x + height * 0.6, rect.get_center().y + fs * 0.36), theme.label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, theme.badge_text)
