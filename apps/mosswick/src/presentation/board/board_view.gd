class_name BoardView
extends Control
## The board (spec §11.1): a tray (molded with a badge and feet, or flat), a
## pool, and tiles or pebbles in region colours, all from the BoardTheme. Tiles sink
## under a finger and spring back, leaves spin in, pieces pop out of their
## tiles, rule breaks pulse red, a hint dims everything outside its focus, and
## a solve sends a hop wave across the board.
##
## It only shows a BoardState and reports taps and drags; it never changes the
## puzzle itself (the screen passes taps to a PuzzleSession).

signal cell_tapped(cell: int)
signal stroke_started
signal cell_painted(cell: int, lay_leaf: bool)
signal stroke_finished

## The largest tile, in design px: a 5×5 board stays the size of a calm card.
const MAX_CELL := 104.0
## A leaf mark's length, as a share of a tile (small and neat).
const LEAF_LENGTH := 0.32
## Seconds between sheens across a gem board.
const SHEEN_EVERY := 6.0

var puzzle: Puzzle
var state: BoardState
var board_theme: BoardTheme
var pieces: PieceSet
var district := "village"

var _colours: Array[Color] = []
## Per-cell animation channels: tile press, leaf growth, solve hop (0..1).
enum { PRESS, LEAF, HOP, GLOW }
var _anim: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
var _piece_views := {}  # cell -> PieceView
var _conflicts := {}
var _focus := {}
## Hint targets: cell -> what "Show me" does there (TARGET_PLACE, ...).
var _targets := {}
enum { TARGET_PLACE = 1, TARGET_MARK, TARGET_REMOVE }
var _hinting := false
var _time := 0.0
## Faint per-region patterns for colour-blind players (Settings).
var show_patterns := false
## Sounds and buzzes; off for the guide's example boards, which replay moves on a loop.
var feedback := true
## Says whether a leaf was laid by auto-mark: Callable(cell) -> bool. Those
## leaves are drawn fainter, so the player's own notes stand out.
var is_auto_mark := Callable()
## `is_stone(cell) -> bool`: a stepping stone, drawn as a pebble, not a leaf.
var is_stone := Callable()
var _speech_cells: Array[RID] = []

var _tray := Rect2()
var _pool := Rect2()
var _grid := Rect2()
var _cell := 0.0
var _badge_h := 0.0

var _down := -1
var _dragging := false
var _lay_leaf := true
var _last_cell := -1
var _last_pos := Vector2.ZERO


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_layout)
	set_process(false)


func setup(p_puzzle: Puzzle, p_board_theme: BoardTheme, p_pieces: PieceSet, p_district := "village") -> void:
	puzzle = p_puzzle
	board_theme = p_board_theme
	pieces = p_pieces
	district = p_district
	state = BoardState.new(puzzle)
	for view: PieceView in _piece_views.values():
		view.queue_free()
	_piece_views.clear()
	_conflicts.clear()
	clear_hint()
	var n := puzzle.cell_count()
	for channel in _anim.size():
		var values := PackedFloat32Array()
		values.resize(n)
		_anim[channel] = values
	_colours = board_theme.colours_for(puzzle)
	_free_speech_cells()
	_layout()


func set_patterns(on: bool) -> void:
	show_patterns = on
	queue_redraw()
	queue_accessibility_update()


## Switches the look at once, even mid-puzzle (spec §11).
func set_board_theme(p_board_theme: BoardTheme) -> void:
	board_theme = p_board_theme
	_colours = board_theme.colours_for(puzzle)
	_layout()  # the badge and feet change where the tray sits
	queue_redraw()


## Shows a new board; `changed` cells animate.
func show_state(next: BoardState, changed: PackedInt32Array) -> void:
	if feedback:
		_play_change(next, changed)
	for cell in changed:
		var before := state.at(cell)
		var after := next.at(cell)
		if after == CellState.PIECE and before != CellState.PIECE:
			_add_piece(cell, true)
		elif before == CellState.PIECE and after != CellState.PIECE:
			_remove_piece(cell)
		_animate(LEAF, cell, 1.0 if after == CellState.MARK else 0.0, 0.28, Tween.TRANS_BACK)
		_bump(cell)
	state = next
	queue_redraw()
	queue_accessibility_update()


## One sound per change, for what matters most in it: a panda arriving beats
## the leaves auto-mark lays around it.
func _play_change(next: BoardState, changed: PackedInt32Array) -> void:
	var sound := ""
	var rank := 0
	for cell in changed:
		var before := state.at(cell)
		var after := next.at(cell)
		var this := ""
		var this_rank := 0
		if after == CellState.PIECE:
			this = "panda"
			this_rank = 4
		elif before == CellState.PIECE:
			this = "panda_off"
			this_rank = 3
		elif after == CellState.MARK:
			this = "leaf"
			this_rank = 2
		else:
			this = "leaf_off"
			this_rank = 1
		if this_rank > rank:
			sound = this
			rank = this_rank
	match sound:
		"panda":
			UiFeedback.play(sound, -3.0, randf_range(0.97, 1.03))
		"panda_off":
			UiFeedback.play(sound, -7.0)
		"leaf":
			UiFeedback.play(sound, -6.0, randf_range(0.9, 1.12))
		"leaf_off":
			UiFeedback.play(sound, -9.0, randf_range(0.9, 1.1))


func show_conflicts(cells: PackedInt32Array) -> void:
	var now := {}
	for cell in cells:
		now[cell] = true
	for cell: int in _piece_views:
		if now.has(cell) != _conflicts.has(cell):
			_piece_views[cell].worry(now.has(cell))
	if feedback and now.size() > _conflicts.size():
		UiFeedback.play("oops", -6.0)  # its feel: a double click
	_conflicts = now
	_update_processing()
	queue_redraw()
	queue_accessibility_update()


## Dims everything but the hint's rows, columns and regions, and rings its cells.
func show_hint(hint: Hint) -> void:
	_focus.clear()
	_targets.clear()
	for unit in hint.focus:
		for cell in unit.cells:
			_focus[cell] = true
	for list: Array in [[hint.mark, TARGET_MARK], [hint.remove, TARGET_REMOVE], [hint.place, TARGET_PLACE]]:
		for cell: int in list[0]:
			_targets[cell] = list[1]
			_focus[cell] = true
	_hinting = not _focus.is_empty()
	_update_processing()
	queue_redraw()
	queue_accessibility_update()


func clear_hint() -> void:
	_focus.clear()
	_targets.clear()
	_hinting = false
	_update_processing()
	queue_redraw()


## The solve: a diagonal hop wave, every piece cheers, confetti falls.
func celebrate() -> void:
	clear_hint()
	if UiFeedback.reduced_motion():
		for view: PieceView in _piece_views.values():
			view.cheer()
		return
	# A wave of soft light crosses the board corner to corner; each tile
	# lifts a little as it passes, and every piece lifts with a puff of spores.
	for cell in puzzle.cell_count():
		var delay := (puzzle.row_of(cell) + puzzle.column_of(cell)) * 0.055
		var glow := create_tween()
		glow.tween_interval(delay)
		glow.tween_method(_set_value.bind(GLOW, cell), 0.0, 1.0, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		glow.tween_method(_set_value.bind(GLOW, cell), 1.0, 0.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var hop := create_tween()
		hop.tween_interval(delay)
		hop.tween_method(_set_value.bind(HOP, cell), 0.0, 1.0, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		hop.tween_method(_set_value.bind(HOP, cell), 1.0, 0.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		if _piece_views.has(cell):
			_piece_views[cell].cheer(delay)


## Centre of a cell in this control's coordinates (for effects).
func cell_center(cell: int) -> Vector2:
	return _face_rect(cell).get_center()


# ---------- drawing ----------

func _draw() -> void:
	if puzzle == null or board_theme == null:
		return
	if puzzle.is_shaped():
		_draw_shaped_tray()
	elif _painted_frame() != null:
		_draw_painted_frame()
	elif board_theme.is_ornate():
		OrnateFrame.draw(self, _tray, _pool, board_theme, _time)
	else:
		_draw_tray()
	if board_theme.joined:
		for cell in puzzle.cell_count():
			if puzzle.is_on(cell):
				_draw_wash(cell)
		_draw_ink()
	for cell in puzzle.cell_count():
		if puzzle.is_on(cell):
			_draw_tile(cell)
	if board_theme.is_gem():
		_draw_gem_borders()


func _draw_tray() -> void:
	var side := _tray.size.x
	var radius := side * 0.075
	if board_theme.flat:
		Smooth.rounded_rect(self, _tray, radius, board_theme.tray, 3.0, board_theme.tray_dark)
		Smooth.rounded_rect(self, _pool, radius * 0.7, board_theme.pool)
		_draw_badge()
		return
	var lip := side * 0.022
	Smooth.rounded_rect(self, Rect2(_tray.position + Vector2(side * 0.01, side * 0.04), _tray.size), radius, Color(0, 0, 0, 0.16))
	for fx: float in ([0.18, 0.5, 0.82] if board_theme.feet else []):
		var foot := Rect2(Vector2(_tray.position.x + side * fx - side * 0.06, _tray.end.y), Vector2(side * 0.12, side * 0.045))
		Smooth.rounded_rect(self, foot, side * 0.02, board_theme.tray_dark.darkened(0.15))
	Smooth.rounded_rect(self, Rect2(_tray.position + Vector2(0, lip), _tray.size), radius, board_theme.tray_dark)
	Smooth.rounded_rect(self, _tray, radius, board_theme.tray)
	Smooth.rounded_rect(self, Rect2(_tray.position + Vector2(radius, side * 0.012), Vector2(side - radius * 2.0, side * 0.018)), side * 0.01, Color(1, 1, 1, 0.22))
	# The pool reads as recessed: a dark rim on top, the pool colour below it.
	var pool_radius := radius * 0.7
	Smooth.rounded_rect(self, _pool, pool_radius, board_theme.pool.darkened(0.22))
	Smooth.rounded_rect(self, Rect2(_pool.position + Vector2(0, side * 0.012), _pool.size - Vector2(0, side * 0.012)), pool_radius, board_theme.pool)
	_draw_badge()


## A shaped board: the tray and the paper follow the outline. Every cell on
## the board gets a slightly grown rounded square, so together they make a
## soft, stepped outline of the shape.
func _draw_shaped_tray() -> void:
	var margin := _cell * 0.2
	var radius := _cell * 0.18
	for layer: Array in [[margin + 3.0, board_theme.tray_dark], [margin, board_theme.tray], [_cell * 0.04, board_theme.pool]]:
		for cell in puzzle.cell_count():
			if puzzle.is_on(cell):
				var at := _grid.position + Vector2(puzzle.column_of(cell), puzzle.row_of(cell)) * _cell
				Smooth.rounded_rect(self, Rect2(at, Vector2(_cell, _cell)).grow(layer[0]), radius, layer[1])


## Painted Skin: the painted frame around the board, its empty middle filled
## with the deep pool the tiles sit in.
func _painted_frame() -> Texture2D:
	return board_theme.skin_texture("frame") if not puzzle.is_shaped() else null


## It lives: the painted runes, jewels and crystals breathe, crystals glint
## now and then, and two sparks of light run around the gold rim.
func _draw_painted_frame() -> void:
	Smooth.rounded_rect(self, _pool.grow(_cell * 0.06), _cell * 0.18, board_theme.pool)
	draw_texture_rect(_painted_frame(), _tray, false)
	PaintedLife.glows(self, _tray, board_theme.lights["frame"], _time)
	PaintedLife.glints(self, _tray, board_theme.glints["frame"], _time, _tray.size.x * 0.022)
	if not UiFeedback.reduced_motion():
		var hole := Rect2(_tray.position + board_theme.frame_hole.position * _tray.size, board_theme.frame_hole.size * _tray.size)
		PaintedLife.shimmer(self, hole.grow(-_tray.size.x * 0.006), _tray.size.x * 0.035, board_theme.trim, _time, _tray.size.x * 0.015)


## A glass jewel tile: the painted tile coloured for its region (Painted
## Skin), or JewelTile drawn in code; a slow sheen crosses the board every
## few seconds.
func _draw_gem(cell: int, face: Rect2, radius: float, colour: Color, dimmed: bool) -> void:
	colour = colour.lerp(Color.WHITE, 0.42 * _anim[GLOW][cell])
	var painted := board_theme.skin_texture("tile")
	if painted != null:
		draw_texture_rect(painted, face, false, Color(colour.lightened(0.12), 0.55 if dimmed else 1.0))
		# The painting's white shine, put back over the colour, and slow
		# ripples of light moving through the glass.
		Smooth.ellipse(self, face.position + face.size * Vector2(0.4, 0.24), face.size * Vector2(0.24, 0.08), Color(1, 1, 1, 0.1 if dimmed else 0.22))
		JewelTile.ripples(self, face.grow(-face.size.x * 0.12), face.size.x, 0.45 if dimmed else 1.0, _time, cell)
	else:
		JewelTile.draw(self, face, radius, colour, dimmed, _time, cell)
	var inner := face.grow(-face.size.x * 0.06)
	if not UiFeedback.reduced_motion():
		# The sheen: a soft light passing corner to corner, every SHEEN_EVERY s.
		var along := float(puzzle.row_of(cell) + puzzle.column_of(cell)) / maxf(1.0, puzzle.size * 2.0 - 2.0)
		var phase := fmod(_time, SHEEN_EVERY) / 1.6 - 0.2
		var light := clampf(1.0 - absf(along - phase) * 5.0, 0.0, 1.0)
		if light > 0.0:
			Smooth.rounded_rect(self, inner, radius * 0.8, Color(1, 1, 1, 0.22 * light))


## Gem style: thin gold lines along the region borders, in the gaps.
func _draw_gem_borders() -> void:
	var n := puzzle.size
	var w := maxf(2.0, _cell * board_theme.line_width)
	var colour := Color(board_theme.trim, 0.95)
	for cell in puzzle.cell_count():
		if not puzzle.is_on(cell):
			continue
		var at := _grid.position + Vector2(puzzle.column_of(cell), puzzle.row_of(cell)) * _cell
		var right := cell + 1 if puzzle.column_of(cell) < n - 1 else -1
		var below := cell + n if puzzle.row_of(cell) < n - 1 else -1
		if puzzle.is_on(right) and puzzle.region_of(right) != puzzle.region_of(cell):
			draw_rect(Rect2(at.x + _cell - w / 2.0, at.y - w / 2.0, w, _cell + w), colour)
		if puzzle.is_on(below) and puzzle.region_of(below) != puzzle.region_of(cell):
			draw_rect(Rect2(at.x - w / 2.0, at.y + _cell - w / 2.0, _cell + w, w), colour)


func _draw_badge() -> void:
	if board_theme.label == "" or not board_theme.show_label:
		return
	var font := Fonts.display(700)
	var fs := int(_badge_h * 0.5)
	var w := font.get_string_size(board_theme.label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + _badge_h * 1.2
	var rect := Rect2(Vector2(_tray.get_center().x - w / 2.0, _tray.position.y - _badge_h * 0.55), Vector2(w, _badge_h))
	Smooth.rounded_rect(self, Rect2(rect.position + Vector2(0, 5), rect.size), _badge_h / 2.0, board_theme.badge.darkened(0.3))
	Smooth.rounded_rect(self, rect, _badge_h / 2.0, board_theme.badge, 3.0, Color(1, 1, 1, 0.35))
	draw_string(font, Vector2(rect.position.x + _badge_h * 0.6, rect.get_center().y + fs * 0.36), board_theme.label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, board_theme.badge_text)


func _draw_tile(cell: int) -> void:
	var colour := _colours[puzzle.region_of(cell)]
	var dimmed := _hinting and not _focus.has(cell)
	if dimmed:
		colour = _faded(colour)
	var face := _face_rect(cell)
	var depth := _cell * board_theme.depth
	var radius := face.size.x * board_theme.round
	if board_theme.joined:
		# The wash and ink are already down; only the hint glow and marks go on top.
		if _targets.get(cell) == TARGET_PLACE:
			draw_rect(face, Color(Palette.GLOW, 0.35 + 0.3 * _pulse(4.0)))
	else:
		var lip_rect := Rect2(Vector2(face.position.x, _base_rect(cell).position.y + depth), face.size)
		Smooth.rounded_rect(self, lip_rect, radius, colour.darkened(board_theme.lip_shade))
		if _targets.get(cell) == TARGET_PLACE:
			Smooth.glow(self, face, radius, Color(Palette.GLOW, 0.55 + 0.35 * _pulse(4.0)), _cell * 0.14)
		if board_theme.is_gem():
			_draw_gem(cell, face, radius, colour, dimmed)
		else:
			Smooth.rounded_rect(self, face, radius, colour.lerp(Color.WHITE, 0.42 * _anim[GLOW][cell]))
	if board_theme.shine > 0.0 and not board_theme.joined:
		var shine := Rect2(face.position + Vector2(face.size.x * 0.16, face.size.y * 0.08), Vector2(face.size.x * 0.68, face.size.y * 0.2))
		Smooth.rounded_rect(self, shine, shine.size.y / 2.0, Color(1, 1, 1, board_theme.shine if not dimmed else board_theme.shine * 0.4))
	if show_patterns:
		RegionPatterns.draw(self, puzzle.region_of(cell), face, Color(colour.darkened(0.45), 0.3 if not dimmed else 0.15))
	if _conflicts.has(cell):
		_ring(face.grow(_cell * 0.03), radius, maxf(3.0, _cell * 0.06), Color(Palette.BAD, 0.6 + 0.4 * _pulse(7.0)))
	var leaf := _anim[LEAF][cell]
	if is_stone.is_valid() and is_stone.call(cell):
		_draw_stone(face, dimmed)
	elif leaf > 0.01:
		var leaf_colour := board_theme.mark_on(colour)
		var leaf_size := 1.0
		if is_auto_mark.is_valid() and is_auto_mark.call(cell):
			# Smaller and lighter than a leaf the player laid.
			leaf_size = 0.8
			leaf_colour = Color(leaf_colour, leaf_colour.a * 0.55)
		if dimmed:
			leaf_colour = Color(leaf_colour, leaf_colour.a * 0.6)
		if board_theme.is_gem():
			# Engraved in the glass: a light edge below the dark leaf.
			Smooth.circle(self, face.get_center(), _cell * 0.2 * leaf, Color(1, 1, 1, 0.1))
			_draw_leaf(face.get_center() + Vector2(0, maxf(1.0, _cell * 0.018)), leaf * leaf_size, Color(colour.lightened(0.55), 0.5 * leaf_colour.a), leaf)
		_draw_leaf(face.get_center(), leaf * leaf_size, leaf_colour, leaf)
	match _targets.get(cell, 0):
		TARGET_MARK:
			# "Show me" lays a leaf here: a ghost leaf breathes in and out.
			if state.at(cell) != CellState.MARK:
				var ghost := board_theme.mark_on(colour)
				_draw_leaf(face.get_center(), 1.0, Color(ghost, ghost.a * (0.35 + 0.4 * _pulse(4.0))), 1.0)
		TARGET_REMOVE:
			_ring(face.grow(_cell * 0.03), radius, maxf(3.0, _cell * 0.06), Color(Palette.BAD, 0.5 + 0.4 * _pulse(5.0)))


## A moss leaf: a short stem, the leaf, then a soft midrib that stops short of
## the tip. `size` scales it; `growth` (0..1) also turns it as it grows in.
func _draw_leaf(center: Vector2, size_scale: float, colour: Color, growth: float) -> void:
	var angle := -0.65 + (1.0 - growth) * 1.2
	var length := _cell * LEAF_LENGTH * size_scale
	var along := Vector2.RIGHT.rotated(angle)
	Smooth.line(self, PackedVector2Array([center - along * length * 0.5, center - along * length * 0.64]), colour, maxf(2.0, _cell * 0.035))
	Smooth.polygon(self, Glyph.leaf_points(center, length, angle), colour)
	Smooth.line(self, PackedVector2Array([center - along * length * 0.34, center + along * length * 0.22]), Color(colour.darkened(0.3), colour.a * 0.7 * growth), maxf(1.2, _cell * 0.016))


## A stepping stone: a rounded grey pebble with a soft shadow and a shine.
func _draw_stone(face: Rect2, dimmed: bool) -> void:
	var c := face.get_center()
	var r := face.size.x * 0.32
	var alpha := 0.6 if dimmed else 1.0
	Smooth.ellipse(self, c + Vector2(0, r * 0.22), Vector2(r * 1.08, r * 0.8), Color(0.2, 0.15, 0.1, 0.22 * alpha))
	Smooth.ellipse(self, c, Vector2(r * 1.05, r * 0.82), Color(0.56, 0.55, 0.52, alpha))
	Smooth.ellipse(self, c - Vector2(0, r * 0.08), Vector2(r * 0.92, r * 0.66), Color(0.7, 0.69, 0.65, alpha))
	Smooth.ellipse(self, c + Vector2(-r * 0.32, -r * 0.3), Vector2(r * 0.28, r * 0.14), Color(1, 1, 1, 0.45 * alpha))
	Smooth.circle(self, c + Vector2(r * 0.4, r * 0.12), r * 0.09, Color(0.46, 0.45, 0.42, alpha))


## A tile outside the hint's focus fades towards the paper, staying calm.
func _faded(colour: Color) -> Color:
	return colour.lerp(board_theme.pool, 0.62)


## Joined style: a cell's watercolour wash. A pressed cell darkens a little.
func _draw_wash(cell: int) -> void:
	var colour := _colours[puzzle.region_of(cell)]
	if _hinting and not _focus.has(cell):
		colour = _faded(colour)
	colour = colour.darkened(0.12 * _anim[PRESS][cell])
	colour = colour.lerp(Color.WHITE, 0.42 * _anim[GLOW][cell])
	var at := _grid.position + Vector2(puzzle.column_of(cell), puzzle.row_of(cell)) * _cell
	draw_rect(Rect2(at, Vector2(_cell, _cell)).grow(0.5), Color(colour, board_theme.region_alpha))


## Joined style: ink between regions, faint lines inside them, and an inked
## frame whose rounded inside edge also rounds the grid's corners.
func _draw_ink() -> void:
	var n := puzzle.size
	var thick := maxf(2.0, _cell * board_theme.line_width)
	var faint := Color(board_theme.line, board_theme.thin_alpha)
	if puzzle.is_shaped():
		_draw_shaped_ink(thick, faint)
		return
	for cell in puzzle.cell_count():
		var row := puzzle.row_of(cell)
		var column := puzzle.column_of(cell)
		var at := _grid.position + Vector2(column, row) * _cell
		if column < n - 1:
			var split := puzzle.region_of(cell) != puzzle.region_of(cell + 1)
			var w := thick if split else 1.0
			var grow := w / 2.0 if split else 0.0
			draw_rect(Rect2(at.x + _cell - w / 2.0, at.y - grow, w, _cell + grow * 2.0), board_theme.line if split else faint)
		if row < n - 1:
			var split := puzzle.region_of(cell) != puzzle.region_of(cell + n)
			var w := thick if split else 1.0
			var grow := w / 2.0 if split else 0.0
			draw_rect(Rect2(at.x - grow, at.y + _cell - w / 2.0, _cell + grow * 2.0, w), board_theme.line if split else faint)
	var frame := thick * 1.5
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.set_border_width_all(int(ceilf(frame)))
	box.set_corner_radius_all(int(frame * 3.0))
	box.border_color = board_theme.line
	box.corner_detail = 10
	box.anti_aliasing = true
	draw_style_box(box, _grid.grow(frame - 1.0))


## Ink on a shaped board: thin lines inside a region, thick ones between
## regions, and a thick outline wherever the board ends.
func _draw_shaped_ink(thick: float, faint: Color) -> void:
	var n := puzzle.size
	var outline := thick * 1.4
	for cell in puzzle.cell_count():
		if not puzzle.is_on(cell):
			continue
		var row := puzzle.row_of(cell)
		var column := puzzle.column_of(cell)
		var at := _grid.position + Vector2(column, row) * _cell
		var right := cell + 1 if column < n - 1 else -1
		var below := cell + n if row < n - 1 else -1
		if puzzle.is_on(right):
			var split := puzzle.region_of(cell) != puzzle.region_of(right)
			var w := thick if split else 1.0
			draw_rect(Rect2(at.x + _cell - w / 2.0, at.y, w, _cell), board_theme.line if split else faint)
		if puzzle.is_on(below):
			var split := puzzle.region_of(cell) != puzzle.region_of(below)
			var w := thick if split else 1.0
			draw_rect(Rect2(at.x, at.y + _cell - w / 2.0, _cell, w), board_theme.line if split else faint)
		# The outline: every side that faces off the board.
		var half := outline / 2.0
		if not puzzle.is_on(cell - n if row > 0 else -1):
			draw_rect(Rect2(at.x - half, at.y - half, _cell + outline, outline), board_theme.line)
		if not puzzle.is_on(below):
			draw_rect(Rect2(at.x - half, at.y + _cell - half, _cell + outline, outline), board_theme.line)
		if not puzzle.is_on(cell - 1 if column > 0 else -1):
			draw_rect(Rect2(at.x - half, at.y - half, outline, _cell + outline), board_theme.line)
		if not puzzle.is_on(right):
			draw_rect(Rect2(at.x + _cell - half, at.y - half, outline, _cell + outline), board_theme.line)


func _ring(rect: Rect2, radius: float, width: float, color: Color) -> void:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.set_corner_radius_all(int(radius))
	box.set_border_width_all(int(width))
	box.border_color = color
	box.corner_detail = 10
	box.anti_aliasing = true
	draw_style_box(box, rect)


func _pulse(speed: float) -> float:
	return 0.5 + 0.5 * sin(_time * speed)


# ---------- layout ----------

func _layout() -> void:
	if puzzle == null:
		return
	_badge_h = clampf(size.x * 0.075, 36.0, 64.0)
	var top := _badge_h * 0.6 if board_theme.show_label else 4.0
	var feet := size.x * 0.05 if board_theme.feet else size.x * 0.03
	# Small grids keep calm, mid-sized tiles instead of filling the screen.
	var ornate_cap := 0.8 if board_theme.is_ornate() else 0.86
	if board_theme.skin.has("frame"):
		ornate_cap = board_theme.frame_hole.size.x * 0.98
	var side := minf(minf(size.x, size.y - top - feet), puzzle.size * MAX_CELL / ornate_cap)
	var ornate := board_theme.is_ornate() and not puzzle.is_shaped()
	var painted := ornate and _painted_frame() != null
	if painted:
		# The painted frame's own moss and ferns may reach into the page margin.
		side = minf(minf(size.x * 1.08, size.y - top), puzzle.size * MAX_CELL / ornate_cap)
	elif ornate:
		side = minf(side, size.x * 0.93)  # room for the ferns and moss that grow past the frame
	if side <= 0.0:
		return
	# Centred in the space left, so a smaller board doesn't leave a gap below.
	var y := top + maxf(0.0, (size.y - top - feet - side) / 2.0)
	_tray = Rect2(Vector2((size.x - side) / 2.0, y), Vector2(side, side))
	_pool = _tray.grow(-side * (OrnateFrame.BAND / 100.0 if ornate else 0.045))
	if painted:
		# The board is square: the largest square centred in the painted hole.
		var hole := board_theme.frame_hole
		var inner := minf(hole.size.x, hole.size.y) * side
		_pool = Rect2(_tray.position + (hole.get_center()) * side - Vector2(inner, inner) / 2.0, Vector2(inner, inner))
	_grid = _pool.grow(-side * (0.012 if painted else 0.018 if ornate else 0.025))
	_cell = _grid.size.x / puzzle.size
	for cell: int in _piece_views:
		_place_piece(cell)
	queue_redraw()


func _base_rect(cell: int) -> Rect2:
	var gap := _cell * board_theme.gap / 2.0
	var at := _grid.position + Vector2(puzzle.column_of(cell), puzzle.row_of(cell)) * _cell
	var depth := _cell * board_theme.depth
	return Rect2(at + Vector2(gap, gap), Vector2(_cell - gap * 2.0, _cell - gap * 2.0 - depth))


## The tile's top face, moved by press (sinks onto its lip) and hop (jumps).
func _face_rect(cell: int) -> Rect2:
	var rect := _base_rect(cell)
	var depth := _cell * board_theme.depth
	rect.position.y += depth * _anim[PRESS][cell] - _anim[HOP][cell] * _cell * 0.12
	return rect


func _cell_at(point: Vector2) -> int:
	if puzzle == null or _cell <= 0.0 or not _grid.has_point(point):
		return -1
	var local := point - _grid.position
	var column := clampi(int(local.x / _cell), 0, puzzle.size - 1)
	var row := clampi(int(local.y / _cell), 0, puzzle.size - 1)
	return puzzle.index(row, column)


# ---------- pieces ----------

func _add_piece(cell: int, animate: bool) -> void:
	if _piece_views.has(cell) or pieces == null:
		return
	var view := PieceView.new(pieces, district)
	_piece_views[cell] = view
	add_child(view)
	_place_piece(cell)
	if animate:
		view.appear()
		if board_theme.is_gem() and feedback and not UiFeedback.reduced_motion():
			# A jewel board: a little burst of gold sparks as the piece lands.
			Sparkle.burst(self, cell_center(cell), Palette.GLOW, 14, _cell * 0.6)


func _remove_piece(cell: int) -> void:
	var view: PieceView = _piece_views.get(cell)
	if view != null:
		_piece_views.erase(cell)
		view.vanish()


func _place_piece(cell: int) -> void:
	var view: PieceView = _piece_views.get(cell)
	if view == null:
		return
	var face := _face_rect(cell)
	var s := face.size.x * 1.02
	view.size = Vector2(s, s)
	view.position = face.get_center() - Vector2(s / 2.0, s * 0.56)


# ---------- input ----------

func _gui_input(event: InputEvent) -> void:
	if puzzle == null:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_begin(event.position)
		else:
			_end(event.position)
		accept_event()
	elif event is InputEventMouseMotion and _down >= 0 and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		_drag(event.position)
		accept_event()


func _begin(point: Vector2) -> void:
	_down = _cell_at(point)
	_dragging = false
	_last_cell = _down
	_last_pos = point
	if _down >= 0:
		_animate(PRESS, _down, 1.0, 0.06, Tween.TRANS_QUAD)


func _drag(point: Vector2) -> void:
	# Sample along the finger's path so a fast swipe never skips a cell.
	var distance := _last_pos.distance_to(point)
	var steps := maxi(1, ceili(distance / maxf(1.0, _cell * 0.25)))
	for i in range(1, steps + 1):
		var cell := _cell_at(_last_pos.lerp(point, float(i) / steps))
		if cell < 0 or cell == _last_cell:
			continue
		if not _dragging:
			_dragging = true
			_lay_leaf = state.at(_down) != CellState.MARK
			_animate(PRESS, _down, 0.0, 0.25, Tween.TRANS_BACK)
			stroke_started.emit()
			cell_painted.emit(_down, _lay_leaf)
		cell_painted.emit(cell, _lay_leaf)
		_last_cell = cell
	_last_pos = point


func _end(point: Vector2) -> void:
	if _down >= 0:
		_animate(PRESS, _down, 0.0, 0.3, Tween.TRANS_BACK)
		if _dragging:
			stroke_finished.emit()
		elif _cell_at(point) == _down:
			cell_tapped.emit(_down)  # the change it makes is felt (a panda's heavy click, a leaf's tick)
	_down = -1
	_dragging = false


# ---------- screen reader ----------

func _notification(what: int) -> void:
	if what == NOTIFICATION_ACCESSIBILITY_INVALIDATE:
		_speech_cells.clear()  # the server freed them with the parent element
	elif what == NOTIFICATION_ACCESSIBILITY_UPDATE and puzzle != null:
		_update_speech()


## One button element per tile: TalkBack reads it and double-tap taps it.
func _update_speech() -> void:
	var root := get_accessibility_element()
	if not root.is_valid():
		return
	AccessibilityServer.update_set_role(root, AccessibilityServer.ROLE_TABLE)
	AccessibilityServer.update_set_name(root, BoardSpeech.board(puzzle))
	var noun := pieces.noun if pieces != null else "piece"
	for cell in puzzle.cell_count():
		if cell >= _speech_cells.size():
			_speech_cells.append(AccessibilityServer.create_sub_element(root, AccessibilityServer.ROLE_BUTTON, -1))
		var element := _speech_cells[cell]
		if not puzzle.is_on(cell):
			AccessibilityServer.update_set_role(element, AccessibilityServer.ROLE_STATIC_TEXT)
			AccessibilityServer.update_set_name(element, "Outside the board")
			AccessibilityServer.update_set_bounds(element, _base_rect(cell))
			continue
		AccessibilityServer.update_set_role(element, AccessibilityServer.ROLE_BUTTON)
		AccessibilityServer.update_set_name(element, BoardSpeech.cell(state, cell, noun, show_patterns, _conflicts.has(cell), _targets.has(cell)))
		AccessibilityServer.update_set_bounds(element, _base_rect(cell))
		AccessibilityServer.update_add_action(element, AccessibilityServer.ACTION_CLICK, _speech_tap.bind(cell))


func _speech_tap(_data: Variant, cell: int) -> void:
	if puzzle != null and puzzle.is_on(cell):
		cell_tapped.emit(cell)


func _free_speech_cells() -> void:
	for element in _speech_cells:
		if element.is_valid():
			AccessibilityServer.free_element(element)
	_speech_cells.clear()
	queue_accessibility_update()


# ---------- animation helpers ----------

func _bump(cell: int) -> void:
	if UiFeedback.reduced_motion():
		return
	var tween := create_tween()
	tween.tween_method(_set_value.bind(PRESS, cell), _anim[PRESS][cell], 0.7, 0.05)
	tween.tween_method(_set_value.bind(PRESS, cell), 0.7, 0.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _animate(channel: int, cell: int, target: float, seconds: float, trans: int) -> void:
	if UiFeedback.reduced_motion():
		_set_value(target, channel, cell)
		return
	create_tween().tween_method(_set_value.bind(channel, cell), _anim[channel][cell], target, seconds).set_trans(trans).set_ease(Tween.EASE_OUT)


func _set_value(value: float, channel: int, cell: int) -> void:
	if cell < 0 or cell >= _anim[channel].size():
		return  # the board was rebuilt while a tween was still running
	_anim[channel][cell] = value
	if channel != LEAF:
		_place_piece(cell)
	queue_redraw()


func _update_processing() -> void:
	var gem := board_theme != null and board_theme.is_gem()
	set_process(not UiFeedback.reduced_motion() and (_hinting or not _conflicts.is_empty() or gem))


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
