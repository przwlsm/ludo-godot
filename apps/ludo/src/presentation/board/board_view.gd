class_name BoardView
extends BoardSurface
## Draws the board and coins, animates moves, and reports taps on playable coins.
## It only reads GameState; it never changes the rules.
##
## Two layers: the board surface (redrawn only on resize or theme change) and the
## coins above it (redrawn every frame while anything moves, glows or pulses).
## Four seats use the classic cross (BoardLayout); five to eight use the round
## table (RadialLayout). The drawing turns so the person playing sits bottom-left.

const STEP_SECONDS := 0.17
const ENTER_SECONDS := 0.36
const CAPTURE_SECONDS := 0.55
const COIN_RADIUS := 0.35  # grid units
## Frame around the grid, in grid units.
const FRAME := 0.42

## Clockwise quarter turns of the drawing.
var quarter_turns := 0:
	set(value):
		quarter_turns = posmod(value, 4)
		if _surface != null:
			_surface.queue_redraw()

var _state: GameState
var _radial := false
var _positions := {}  # piece id -> Vector2 (grid units, before turning)
var _lift := {}  # piece id -> height above the board, in grid units
var _squash := {}  # piece id -> 0..1, a landing squash that fades
var _moving := {}  # piece id -> true while it travels
var _playable: Array[Piece] = []
var _targets: Array[Vector2] = []
var _time := 0.0
var _shake := 0.0
var _surface: Control
var _tokens: Control
var _effects: Node2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = false
	_surface = _layer(_draw_board)
	_tokens = _layer(_draw_tokens)
	_effects = Node2D.new()
	add_child(_effects)
	resized.connect(_surface.queue_redraw)


func _layer(painter: Callable) -> Control:
	var layer := Control.new()
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.draw.connect(painter)
	add_child(layer)
	return layer


func show_state(state: GameState) -> void:
	_state = state
	_radial = state.player_count() > 4
	_positions.clear()
	_lift.clear()
	_moving.clear()
	for player in state.players:
		for piece in player.pieces:
			_positions[piece.id] = _point(piece)
	_surface.queue_redraw()


## Highlights the coins that can make one of `moves` (stacked coins all light
## up) and marks where each would land.
func show_choices(moves: Array[Move]) -> void:
	_playable.clear()
	_targets.clear()
	var color := GameEngine.controlled_color(_state)
	for piece in _state.player_of(color).pieces:
		for move in moves:
			if piece.progress == move.from_progress:
				_playable.append(piece)
				break
	for move in moves:
		var piece := _state.piece_by_id(move.piece_id)
		_targets.append(_layout_point(piece.color, move.to_progress, BoardLayout.slot_of(piece), _state.player_count()))


func clear_choices() -> void:
	_playable.clear()
	_targets.clear()


## Screen corner (0 top-left, 1 top-right, 2 bottom-right, 3 bottom-left) where
## `color`'s yard is drawn.
func corner_of(color: String) -> int:
	return (PlayerColors.CLASSIC.find(color) + quarter_turns) % 4


## Turns the drawing so `color`'s yard sits at the bottom-left.
func face(color: String, count: int) -> void:
	if count > 4:
		var yard := RadialLayout.arm_angle(RadialLayout.seat_of(color) + 0.5, count)
		turn_angle = 0.75 * PI - yard
	else:
		quarter_turns = 3 - PlayerColors.CLASSIC.find(color)
	if _surface != null:
		_surface.queue_redraw()


## Where `color`'s yard is drawn, in this control's coordinates.
func yard_position(color: String) -> Vector2:
	if _radial:
		return _to_screen(RadialLayout.yard_center(color, _state.player_count()))
	return _to_screen(Vector2(BoardLayout.YARD_ORIGIN[color]) + Vector2(3, 3))


## Hops the coin square by square, then knocks any captured coins home.
func animate_move(move: Move, before: GameState, after: GameState) -> void:
	clear_choices()
	var piece := before.piece_by_id(move.piece_id)
	var count := before.player_count()
	var slot := BoardLayout.slot_of(piece)
	_moving[move.piece_id] = true
	if move.from_progress == Piece.YARD:
		coin_entered.emit(piece.color)
		await _arc(move.piece_id, _layout_point(piece.color, 1, slot, count), ENTER_SECONDS / speed, 1.3)
		hopped.emit()
	else:
		for progress in range(move.from_progress + 1, move.to_progress + 1):
			await _arc(move.piece_id, _layout_point(piece.color, progress, slot, count), STEP_SECONDS / speed, 0.5)
			if not is_inside_tree():
				return
			hopped.emit()
	_moving.erase(move.piece_id)

	if not move.captured_ids.is_empty():
		_shake = 1.0
		var at := _to_screen(_positions[move.piece_id])
		coin_captured.emit(at)
		Sparkle.burst(_effects, at, Color.WHITE, 26, _cell())
		var flight: Signal
		for id in move.captured_ids:
			var captured := before.piece_by_id(id)
			Sparkle.burst(_effects, at, BoardThemes.seat(board_id, captured.color), 18, _cell())
			_moving[id] = true
			var home := _layout_point(captured.color, Piece.YARD, BoardLayout.slot_of(captured), count)
			flight = _arc(id, home, CAPTURE_SECONDS / speed, 3.2)
		await flight
		if not is_inside_tree():
			return

	if move.to_progress == LudoBoard.finish_progress(count):
		var at := _to_screen(_positions[move.piece_id])
		coin_home.emit(piece.color, at)
		Sparkle.burst(_effects, at, BoardThemes.seat(board_id, piece.color), 34, _cell() * 1.4)
		Sparkle.burst(_effects, at, Palette.GOLD_LIGHT, 20, _cell())
	show_state(after)


## Moves one coin along an arc: eased across, lifted in a parabola, squashed on landing.
func _arc(id: String, target: Vector2, seconds: float, height: float) -> Signal:
	var start: Vector2 = _positions[id]
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		_positions[id] = start.lerp(target, t)
		_lift[id] = 4.0 * t * (1.0 - t) * height
	, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		_lift[id] = 0.0
		_squash[id] = 1.0
	)
	return tween.finished


func _process(delta: float) -> void:
	_time += delta
	for id in _squash.keys():
		_squash[id] *= exp(-delta * 16.0)
		if _squash[id] < 0.02:
			_squash.erase(id)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 3.2)
		var amount := _shake * _shake * _cell() * 0.22
		var offset := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * amount
		_surface.position = offset
		_tokens.position = offset
	elif _surface.position != Vector2.ZERO:
		_surface.position = Vector2.ZERO
		_tokens.position = Vector2.ZERO
	_tokens.queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if _playable.is_empty():
		return
	var tap := event as InputEventMouseButton
	if tap != null and tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
		var best: Piece = null
		var best_distance := _cell() * 0.95
		for piece in _playable:
			var distance := tap.position.distance_to(_to_screen(_positions[piece.id]))
			if distance < best_distance:
				best = piece
				best_distance = distance
		if best != null:
			accept_event()
			piece_tapped.emit(best)


# ---------- geometry ----------

func _grid() -> float:
	return RadialLayout.grid(_state.player_count()) if _radial else float(BoardLayout.GRID)


func _cell() -> float:
	if _state == null:
		return minf(size.x, size.y) / (BoardLayout.GRID + FRAME * 2.0)
	return minf(size.x, size.y) / (_grid() + FRAME * 2.0)


func _origin() -> Vector2:
	return (size - Vector2.ONE * _cell() * _grid()) / 2.0


func _layout_point(color: String, progress: int, slot: int, count: int) -> Vector2:
	if count > 4:
		return RadialLayout.point_for(color, progress, slot, count)
	return BoardLayout.point_for(color, progress, slot, count)


## Turns a grid point by the board's quarter turns, around the centre.
func _turn(grid: Vector2) -> Vector2:
	if _radial:
		var c := Vector2.ONE * _grid() / 2.0
		return c + (grid - c).rotated(turn_angle)
	var p := grid
	for i in quarter_turns:
		p = Vector2(BoardLayout.GRID - p.y, p.x)
	return p


func _to_screen(grid: Vector2) -> Vector2:
	return _origin() + _turn(grid) * _cell()


## Screen rectangle of a grid rectangle, after turning.
func _rect(grid_origin: Vector2, grid_size: Vector2) -> Rect2:
	var center := _to_screen(grid_origin + grid_size / 2.0)
	var extent := grid_size * _cell()
	if quarter_turns % 2 == 1:
		extent = Vector2(extent.y, extent.x)
	return Rect2(center - extent / 2.0, extent)


func _point(piece: Piece) -> Vector2:
	return _layout_point(piece.color, piece.progress, BoardLayout.slot_of(piece), _state.player_count())


func _seat(color: String) -> Color:
	return BoardThemes.seat(board_id, color)


func _in_game(color: String) -> bool:
	return _state != null and _state.player_of(color) != null


# ---------- board layer ----------

func _draw_board() -> void:
	if _state == null:
		return
	if _radial:
		_draw_round_table()
		return
	var cell := _cell()
	var grid_rect := Rect2(_origin(), Vector2.ONE * cell * BoardLayout.GRID)
	var frame := BoardThemes.frame(board_id)
	var tile := BoardThemes.tile(board_id)

	# The frame: a thick rounded slab with a soft shadow, a darker lip below and
	# a sheen along the top edge.
	var slab := grid_rect.grow(cell * FRAME)
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = frame.darkened(0.35)
	shadow.set_corner_radius_all(int(cell * 0.75))
	shadow.corner_detail = 12
	shadow.shadow_color = Color(Palette.SHADOW, 0.3)
	shadow.shadow_size = int(cell * 1.1)
	shadow.shadow_offset = Vector2(0, cell * 0.45)
	_surface.draw_style_box(shadow, slab)
	Smooth.rounded_rect(_surface, Rect2(slab.position, slab.size - Vector2(0, cell * 0.14)), cell * 0.75, frame)
	Smooth.rounded_rect(_surface, Rect2(slab.position + Vector2(cell * 0.5, cell * 0.08), Vector2(slab.size.x - cell, cell * 0.16)), cell * 0.08, Color(1, 1, 1, 0.22))
	Smooth.rounded_rect(_surface, grid_rect.grow(cell * 0.06), cell * 0.4, frame.darkened(0.25))
	Smooth.rounded_rect(_surface, grid_rect, cell * 0.36, tile)

	for color in PlayerColors.CLASSIC:
		_draw_yard(color)

	var track := BoardLayout.track()
	for square in track.size():
		_draw_cell(Vector2(track[square]), Color.WHITE.lerp(tile, 0.45))
	for color in PlayerColors.CLASSIC:
		var tint := _seat(color)
		var entry := LudoBoard.entry_square(color)
		_draw_cell(Vector2(track[entry]), tint)
		_draw_arrow(Vector2(track[entry]) + Vector2(0.5, 0.5), Vector2(track[(entry + 1) % 52]) - Vector2(track[entry]), Color(1, 1, 1, 0.92))
		for home_cell in BoardLayout.HOME[color]:
			_draw_cell(Vector2(home_cell), tint)
		var turn_cell := Vector2(track[(entry + 50) % 52])
		_draw_arrow(turn_cell + Vector2(0.5, 0.5), Vector2(BoardLayout.HOME[color][0]) - turn_cell, Color(tint, 0.85))
	for square in track.size():
		if LudoBoard.is_safe_square(square) and not _is_entry(square):
			var center := _to_screen(BoardLayout.cell_center(track[square]))
			Smooth.polygon(_surface, Smooth.star(center + Vector2(0, cell * 0.03), cell * 0.36, 0.46), BoardThemes.star(board_id).darkened(0.12))
			Smooth.polygon(_surface, Smooth.star(center, cell * 0.34, 0.46), BoardThemes.star(board_id))

	_draw_center()


func _is_entry(square: int) -> bool:
	for color in PlayerColors.CLASSIC:
		if LudoBoard.entry_square(color) == square:
			return true
	return false


func _draw_yard(color: String) -> void:
	var cell := _cell()
	var tint := _seat(color)
	if not _in_game(color):
		tint = tint.lerp(Color(0.6, 0.6, 0.62), 0.55)
	var origin := Vector2(BoardLayout.YARD_ORIGIN[color])
	var outer := _rect(origin, Vector2(6, 6)).grow(-cell * 0.1)
	Smooth.rounded_rect(_surface, outer, cell * 0.8, tint.darkened(0.12))
	Smooth.rounded_rect(_surface, Rect2(outer.position, outer.size - Vector2(0, cell * 0.1)), cell * 0.8, tint)
	Smooth.rounded_rect(_surface, Rect2(outer.position + Vector2(cell * 0.4, cell * 0.12), Vector2(outer.size.x - cell * 0.8, cell * 0.5)), cell * 0.25, Color(1, 1, 1, 0.18))
	var nest := _rect(origin + Vector2(0.85, 0.85), Vector2(4.3, 4.3))
	Smooth.rounded_rect(_surface, nest.grow(cell * 0.06), cell * 0.68, tint.darkened(0.22))
	Smooth.rounded_rect(_surface, nest, cell * 0.62, BoardThemes.tile(board_id))
	for slot: Vector2 in BoardLayout.YARD_SLOTS:
		var center := _to_screen(origin + slot)
		Smooth.circle(_surface, center + Vector2(0, cell * 0.05), cell * 0.56, tint.darkened(0.15))
		Smooth.circle(_surface, center, cell * 0.54, tint.lightened(0.62))
		Smooth.ring(_surface, center, cell * 0.54, cell * 0.07, tint.lightened(0.15))


func _draw_cell(grid: Vector2, fill: Color) -> void:
	var cell := _cell()
	var rect := _rect(grid, Vector2.ONE).grow(-cell * 0.05)
	Smooth.rounded_rect(_surface, rect, cell * 0.2, fill.darkened(0.1))
	Smooth.rounded_rect(_surface, Rect2(rect.position, rect.size - Vector2(0, cell * 0.06)), cell * 0.2, fill)


## A soft chevron at a grid point, pointing along `direction` (grid units).
func _draw_arrow(grid_center: Vector2, direction: Vector2, color: Color) -> void:
	var cell := _cell()
	var center := _to_screen(grid_center)
	var forward := (_to_screen(grid_center + direction.normalized()) - center).normalized()
	var side := Vector2(-forward.y, forward.x)
	var tip := center + forward * cell * 0.2
	var points := PackedVector2Array([tip - forward * cell * 0.3 + side * cell * 0.24, tip, tip - forward * cell * 0.3 - side * cell * 0.24])
	Smooth.line(_surface, points, color, cell * 0.11)


func _draw_center() -> void:
	var cell := _cell()
	var middle := _to_screen(Vector2(7.5, 7.5))
	for color in PlayerColors.CLASSIC:
		var corners := PackedVector2Array()
		for corner in BoardLayout.CENTER_TRIANGLES[color]:
			corners.append(_to_screen(corner))
		Smooth.polygon(_surface, corners, _seat(color))
		var base := (corners[0] + corners[1]) / 2.0
		Smooth.polygon(_surface, PackedVector2Array([corners[0], corners[1], base.lerp(middle, 0.35)]), Color(1, 1, 1, 0.12))
	Textures.draw_at(_surface, Textures.soft(), middle + Vector2(0, cell * 0.08), cell * 0.9, Color(0, 0, 0, 0.22))
	Textures.draw_at(_surface, Textures.disc(), middle, cell * 0.6, Color.WHITE)
	Icon.paint(_surface, "crown", Rect2(middle - Vector2.ONE * cell * 0.38, Vector2.ONE * cell * 0.76), Palette.GOLD_DEEP)


# ---------- coin layer ----------

func _draw_tokens() -> void:
	if _state == null:
		return
	var cell := _cell()
	var pulse := 0.5 + 0.5 * sin(_time * 4.2)

	_draw_turn_glow(pulse)

	for target in _targets:
		var at := _to_screen(target)
		var tint := _seat(GameEngine.controlled_color(_state))
		Smooth.ring(_tokens, at, cell * (0.3 + 0.08 * pulse), cell * 0.07, Color(tint, 0.55 + 0.35 * pulse))
		Smooth.circle(_tokens, at, cell * 0.11, Color(tint, 0.8))

	# Group coins that share a spot so a stack fans out instead of hiding coins.
	var groups := {}
	for player in _state.players:
		for piece in player.pieces:
			var key := Vector2i((_positions[piece.id] * 10.0).round())
			if _moving.has(piece.id):
				key = Vector2i(-999 - groups.size(), 0)
			if not groups.has(key):
				groups[key] = []
			groups[key].append(piece)

	var draws := []
	for key in groups:
		var stack: Array = groups[key]
		for i in stack.size():
			var piece: Piece = stack[i]
			var spread := Vector2.ZERO
			if stack.size() > 1:
				var angle := -PI / 2 + i * TAU / stack.size()
				spread = Vector2(cos(angle), sin(angle)) * 0.17
			var center := _to_screen(_positions[piece.id]) + spread * cell
			draws.append({"piece": piece, "center": center, "scale": 0.76 if stack.size() > 1 else 1.0})
	draws.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var la: float = _lift.get(a.piece.id, 0.0)
		var lb: float = _lift.get(b.piece.id, 0.0)
		if (la > 0.0) != (lb > 0.0):
			return lb > 0.0
		return a.center.y < b.center.y
	)
	for entry in draws:
		_draw_coin(entry.piece, entry.center, entry.scale, pulse)


## The seat on turn: its yard (or wedge, on a round table) glows.
func _draw_turn_glow(pulse: float) -> void:
	if active_color == "" or not _in_game(active_color):
		return
	if _radial:
		_draw_wedge_glow(active_color, pulse)
		return
	var cell := _cell()
	var yard := _rect(Vector2(BoardLayout.YARD_ORIGIN[active_color]), Vector2(6, 6)).grow(-cell * 0.1)
	Smooth.glow(_tokens, yard, cell * 0.8, Color(_seat(active_color).lightened(0.3), 0.55 + 0.45 * pulse), cell * (0.38 + 0.12 * pulse))
	var rim := StyleBoxFlat.new()
	rim.draw_center = false
	rim.set_corner_radius_all(int(cell * 0.8))
	rim.corner_detail = 12
	rim.set_border_width_all(maxi(2, int(cell * 0.08)))
	rim.border_color = Color(1, 1, 1, 0.65 + 0.35 * pulse)
	rim.anti_aliasing = true
	_tokens.draw_style_box(rim, yard)


func _draw_coin(piece: Piece, base: Vector2, scale: float, pulse: float) -> void:
	var cell := _cell()
	var radius := cell * COIN_RADIUS * scale
	var tint := _seat(piece.color)
	var playable := _playable.has(piece)
	var lift: float = _lift.get(piece.id, 0.0) * cell * 0.5
	if playable:
		lift += (0.5 + 0.5 * sin(_time * 7.0)) * cell * 0.14
	var squash: float = _squash.get(piece.id, 0.0)
	var height := clampf(lift / (cell * 1.2), 0.0, 1.0)

	# The shadow stays on the board, shrinking and fading as the coin rises.
	Textures.draw_at(_tokens, Textures.soft(), base + Vector2(0, radius * 0.42), Vector2(radius * (1.15 - 0.35 * height), radius * (0.6 - 0.2 * height)), Color(0, 0, 0, 0.5 - 0.25 * height))
	if playable:
		Textures.draw_at(_tokens, Textures.soft(), base, radius * (2.0 + 0.3 * pulse), Color(tint.lightened(0.4), 0.55 + 0.25 * pulse))

	var body := base - Vector2(0, lift + radius * 0.12)
	var r := Vector2(radius * (1.0 + 0.14 * squash), radius * (1.0 - 0.14 * squash))
	Textures.draw_at(_tokens, Textures.disc(), body + Vector2(0, radius * 0.2), r, tint.darkened(0.5))
	Textures.draw_at(_tokens, Textures.disc(), body + Vector2(0, radius * 0.1), r, tint.darkened(0.28))
	Textures.draw_at(_tokens, Textures.dome(), body, r, tint.lightened(0.08))
	Smooth.ring(_tokens, body, radius * 0.6, maxf(1.5, radius * 0.1), tint.darkened(0.2))
	Textures.draw_at(_tokens, Textures.dome(), body, r * 0.44, tint.lightened(0.22))
	Textures.draw_at(_tokens, Textures.soft(), body + Vector2(-radius * 0.3, -radius * 0.36), radius * 0.42, Color(1, 1, 1, 0.6))
	if playable:
		Smooth.ring(_tokens, body, radius * (1.18 + 0.1 * pulse), maxf(2.0, cell * 0.06), Color(1, 1, 1, 0.75 + 0.25 * pulse))


# ---------- round table (5 to 8 seats) ----------

func _draw_round_table() -> void:
	var count := _state.player_count()
	var cell := _cell()
	var grid_rect := Rect2(_origin(), Vector2.ONE * cell * _grid())
	var frame := BoardThemes.frame(board_id)
	var tile := BoardThemes.tile(board_id)
	var slab := grid_rect.grow(cell * FRAME)
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = frame.darkened(0.35)
	shadow.set_corner_radius_all(int(cell * 1.4))
	shadow.corner_detail = 16
	shadow.shadow_color = Color(Palette.SHADOW, 0.3)
	shadow.shadow_size = int(cell * 1.1)
	shadow.shadow_offset = Vector2(0, cell * 0.45)
	_surface.draw_style_box(shadow, slab)
	Smooth.rounded_rect(_surface, Rect2(slab.position, slab.size - Vector2(0, cell * 0.14)), cell * 1.4, frame)
	Smooth.rounded_rect(_surface, grid_rect.grow(cell * 0.06), cell * 1.1, frame.darkened(0.25))
	Smooth.rounded_rect(_surface, grid_rect, cell * 1.0, tile)

	var seats: Array = PlayerColors.ALL.slice(0, count)
	for color: String in seats:
		var tint := _seat(color)
		var wedge := _screen_points(RadialLayout.yard_triangle(color, count))
		Smooth.polygon(_surface, wedge, tint.darkened(0.12))
		Smooth.polygon(_surface, _shrink(wedge, 0.9), tint)
		Smooth.polygon(_surface, _shrink(wedge, 0.66), Color(tint.lightened(0.55), 0.85))
		for slot in 4:
			var well := _to_screen(RadialLayout.point_for(color, Piece.YARD, slot, count))
			Smooth.circle(_surface, well + Vector2(0, cell * 0.05), cell * 0.56, tint.darkened(0.15))
			Smooth.circle(_surface, well, cell * 0.54, tint.lightened(0.62))
			Smooth.ring(_surface, well, cell * 0.54, cell * 0.07, tint.lightened(0.15))

	var track := RadialLayout.track(count)
	for square in track.size():
		_cell_at(track[square][0], track[square][1], Color.WHITE.lerp(tile, 0.45))
	for color: String in seats:
		var tint := _seat(color)
		var entry := LudoBoard.entry_square(color)
		_cell_at(track[entry][0], track[entry][1], tint)
		_draw_arrow(track[entry][0], track[(entry + 1) % track.size()][0] - track[entry][0], Color(1, 1, 1, 0.92))
		var lane := RadialLayout.home(color, count)
		for step in lane.size():
			_cell_at(lane[step], RadialLayout.arm_angle(RadialLayout.seat_of(color), count), tint)
	for square in track.size():
		if LudoBoard.is_safe_square(square, count) and not _is_entry_of(square, seats):
			var center := _to_screen(track[square][0])
			Smooth.polygon(_surface, Smooth.star(center + Vector2(0, cell * 0.03), cell * 0.36, 0.46), BoardThemes.star(board_id).darkened(0.12))
			Smooth.polygon(_surface, Smooth.star(center, cell * 0.34, 0.46), BoardThemes.star(board_id))

	# The hub: one sector per seat, where finished coins rest, and the crown.
	var hub := RadialLayout.center(count)
	var radius := RadialLayout.inner(count) - 0.35
	Smooth.circle(_surface, _to_screen(hub), cell * (radius + 0.25), tile.darkened(0.12))
	for color: String in seats:
		var arm := RadialLayout.arm_angle(RadialLayout.seat_of(color), count)
		var points := PackedVector2Array([_to_screen(hub)])
		for i in 13:
			var a := arm - PI / count + i * (TAU / count) / 12.0
			points.append(_to_screen(hub + Vector2(cos(a), sin(a)) * radius))
		Smooth.polygon(_surface, points, _seat(color))
	var middle := _to_screen(hub)
	Textures.draw_at(_surface, Textures.soft(), middle + Vector2(0, cell * 0.08), cell * 1.1, Color(0, 0, 0, 0.22))
	Textures.draw_at(_surface, Textures.disc(), middle, cell * 0.75, Color.WHITE)
	Icon.paint(_surface, "crown", Rect2(middle - Vector2.ONE * cell * 0.48, Vector2.ONE * cell * 0.96), Palette.GOLD_DEEP)


## One track cell on the round table, square to its arm.
func _cell_at(grid: Vector2, arm_angle: float, fill: Color) -> void:
	var cell := _cell()
	_surface.draw_set_transform(_to_screen(grid), arm_angle + turn_angle + PI / 2.0, Vector2.ONE)
	var half := cell * 0.45
	Smooth.rounded_rect(_surface, Rect2(-half, -half, half * 2.0, half * 2.0), cell * 0.2, fill.darkened(0.1))
	Smooth.rounded_rect(_surface, Rect2(-half, -half, half * 2.0, half * 2.0 - cell * 0.06), cell * 0.2, fill)
	_surface.draw_set_transform(Vector2.ZERO)


func _is_entry_of(square: int, seats: Array) -> bool:
	for color: String in seats:
		if LudoBoard.entry_square(color) == square:
			return true
	return false


func _screen_points(grid_points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in grid_points:
		out.append(_to_screen(p))
	return out


## The polygon scaled towards its centre by `factor`.
func _shrink(points: PackedVector2Array, factor: float) -> PackedVector2Array:
	var center := Vector2.ZERO
	for p in points:
		center += p
	center /= points.size()
	var out := PackedVector2Array()
	for p in points:
		out.append(center + (p - center) * factor)
	return out


## The turn glow on a round table: soft rings of light around the yard wedge.
func _draw_wedge_glow(color: String, pulse: float) -> void:
	var cell := _cell()
	var wedge := _screen_points(RadialLayout.yard_triangle(color, _state.player_count()))
	wedge.append(wedge[0])
	var tint := _seat(color).lightened(0.3)
	for layer in [[0.9, 0.12], [0.55, 0.25], [0.22, 0.9]]:
		_tokens.draw_polyline(wedge, Color(tint if layer[1] < 0.5 else Color.WHITE, layer[1] * (0.55 + 0.45 * pulse)), cell * layer[0], true)
