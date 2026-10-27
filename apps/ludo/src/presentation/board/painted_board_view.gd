class_name PaintedBoardView
extends BoardView
## The board on a painted table (PaintedThemes): the picture fills the screen
## and its painted track is the board (squares painted against the rules are
## quietly repainted from the picture's own stone), and glossy pawns stand in
## the painted yards' sockets. The
## picture never turns, so each seat keeps the realm painted for it. Moves,
## hops, captures, stacking and taps all work as on the flat board.

var theme_id := PaintedThemes.ORDER[0]

var _theme: Dictionary
var _image: Texture2D
var _pawns := {}  # seat -> Texture2D
## Squares repainted to match the rules: cell -> tint, and the plain painted
## tile they are repainted with (picture pixels).
var _fixes := {}
var _plain_tile := Rect2()
## The picture blurred, for the backdrop beyond its edges.
var _blurred: Texture2D


func _ready() -> void:
	_theme = PaintedThemes.get_theme(theme_id)
	_image = load(_theme.image)
	_blurred = _blur(_image)
	for seat: String in _theme.pawns:
		_pawns[seat] = Art.texture(_theme.pawns[seat])
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	super._ready()


## A soft, blurred copy of a picture: shrunk to a few dozen pixels and drawn
## large with filtering.
static func _blur(texture: Texture2D) -> Texture2D:
	var small := texture.get_image()
	if small.is_compressed():
		small.decompress()
	small.resize(48, int(48.0 * small.get_height() / small.get_width()), Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(small)


## The picture fills the screen; there is no slot to fit.
func fit_to(_rect: Rect2) -> void:
	pass


## The picture does not turn: every seat keeps its painted realm.
func face(_color: String, _count: int) -> void:
	quarter_turns = 0


func seat_color(color: String) -> Color:
	return _theme.colors.get(color, super.seat_color(color))


func seat_name(color: String) -> String:
	return _theme.names.get(color, super.seat_name(color))


func portrait_seat(color: String) -> String:
	return _theme.portraits.get(color, color)


func dice_style() -> String:
	return _theme.get("dice", "")


func _seat(color: String) -> Color:
	return seat_color(color)


# ---------- geometry: board grid -> picture -> screen ----------

## How the picture sits on screen: as wide as the screen, centred (a tall
## phone trims sky and clouds); on a wide screen, as tall as it. A theme with a
## `focus_width` may zoom in until just that much of the picture fills the
## width, trimming the edges, so the board is as big as it can be.
func _scale() -> float:
	var picture := Vector2(_image.get_size())
	var wide := size.x / picture.x
	if _theme.has("focus_width"):
		return maxf(wide, minf(size.x / _theme.focus_width, size.y * 0.85 / picture.y))
	return wide if picture.y * wide >= size.y * 0.8 else size.y * 0.8 / picture.y


func _image_origin() -> Vector2:
	return (size - Vector2(_image.get_size()) * _scale()) / 2.0


func _from_image(p: Vector2) -> Vector2:
	return _image_origin() + p * _scale()


func _to_screen(grid: Vector2) -> Vector2:
	return _from_image(_to_image(grid))


## Where a grid point is in the picture. Painted boards may draw the side arms
## and the up-down arms at different scales (perspective), so each has its own
## maps: h_x / h_y for the side arms, v_x / v_y for the up-down ones (both
## default to grid_x / grid_y). Between them (the centre, the corners) the two
## blend smoothly, so a pawn turning a corner glides without a jump.
func _to_image(g: Vector2) -> Vector2:
	var hx: Array = _theme.get("h_x", _theme.grid_x)
	var hy: Array = _theme.get("h_y", _theme.grid_y)
	var vx: Array = _theme.get("v_x", _theme.grid_x)
	var vy: Array = _theme.get("v_y", _theme.grid_y)
	var side := clampf(maxf(6.0 - g.x, g.x - 9.0) + 0.5, 0.0, 1.0)
	var updown := clampf(maxf(6.0 - g.y, g.y - 9.0) + 0.5, 0.0, 1.0)
	return Vector2(lerpf(_piece(g.x, vx), _piece(g.x, hx), side), lerpf(_piece(g.y, hy), _piece(g.y, vy), updown))


## The grid point drawn at a picture pixel: the inverse of _to_image, found
## by a few steps of Newton's method from a first guess.
func _from_picture(p: Vector2) -> Vector2:
	var g := Vector2(_unpiece(p.x, _theme.get("h_x", _theme.grid_x)), _unpiece(p.y, _theme.get("v_y", _theme.grid_y)))
	for i in 8:
		var at := _to_image(g)
		var dx := (_to_image(g + Vector2(0.01, 0)) - at) / 0.01
		var dy := (_to_image(g + Vector2(0, 0.01)) - at) / 0.01
		var miss := p - at
		g += Vector2(miss.x / maxf(0.001, dx.x), miss.y / maxf(0.001, dy.y))
	return g


## Piecewise-linear lookup through [grid line, pixel] pairs.
static func _piece(g: float, pairs: Array) -> float:
	for i in pairs.size() - 1:
		if g <= pairs[i + 1][0] or i == pairs.size() - 2:
			var a: Array = pairs[i]
			var b: Array = pairs[i + 1]
			return lerpf(a[1], b[1], (g - a[0]) / float(b[0] - a[0]))
	return 0.0


## The inverse, from a picture pixel back to the grid.
static func _unpiece(px: float, pairs: Array) -> float:
	for i in pairs.size() - 1:
		if px <= pairs[i + 1][1] or i == pairs.size() - 2:
			var a: Array = pairs[i]
			var b: Array = pairs[i + 1]
			return lerpf(a[0], b[0], (px - a[1]) / float(b[1] - a[1]))
	return 0.0


## Pawns in a yard stand in the painted platform's sockets.
func _layout_point(color: String, progress: int, slot: int, count: int) -> Vector2:
	if progress == Piece.YARD and _theme.sockets.has(color):
		return _from_picture(_theme.sockets[color][slot % 4])
	return super._layout_point(color, progress, slot, count)


## A screen rectangle covering a grid rectangle.
func _rect(grid_origin: Vector2, grid_size: Vector2) -> Rect2:
	var a := _to_screen(grid_origin)
	return Rect2(a, _to_screen(grid_origin + grid_size) - a)


## One track square on screen (arm squares are a touch smaller than the centre's).
func _cell() -> float:
	if _image == null or size.x <= 0.0:
		return 32.0
	var hx: Array = _theme.get("h_x", _theme.grid_x)
	return (hx[1][1] - hx[0][1]) / 6.0 * _scale()


# ---------- the board layer ----------

## The painted track is the board. Only a seat's square (its home column or
## start) painted in another seat's colour is repainted, with a clean stone
## tile from the same picture tinted in the right colour, so it blends in.
func _draw_board() -> void:
	if _image == null:
		return
	var s := _surface
	# Beyond the picture: the same picture, blurred and dimmed, filling the
	# screen, so the edges fade into the scene instead of into a flat colour.
	var picture := Vector2(_image.get_size())
	var cover := maxf(size.x / picture.x, size.y / picture.y) * 1.08
	s.draw_texture_rect(_blurred, Rect2((size - picture * cover) / 2.0, picture * cover), false, Color(0.62, 0.62, 0.68))
	s.draw_texture_rect(_image, Rect2(_image_origin(), picture * _scale()), false)
	if _state == null or _radial:
		return
	if _theme.has("arms"):
		_draw_arms()
		return
	_draw_covers()
	_draw_ghosts()
	if _fixes.is_empty():
		_plan_fixes()
	for cell: Vector2i in _fixes:
		var tint: Color = _fixes[cell]
		# Grout first, so no old paint shows between repainted squares.
		var whole := _rect(Vector2(cell), Vector2.ONE)
		s.draw_rect(whole.grow(_cell() * 0.02), Color("#5a4a3c"))
		s.draw_texture_rect_region(_image, whole.grow(-_cell() * 0.07), _plain_tile, tint)
	# Soft gold stars on the safe squares, like inlays in the stone.
	var track := BoardLayout.track()
	for square in track.size():
		if LudoBoard.is_safe_square(square) and not _is_entry(square):
			var at := _to_screen(Vector2(track[square]) + Vector2(0.5, 0.5))
			Smooth.polygon(s, Smooth.star(at + Vector2(0, _cell() * 0.04), _cell() * 0.26), Color(0.2, 0.12, 0.0, 0.35))
			Smooth.polygon(s, Smooth.star(at, _cell() * 0.26), Color(1.0, 0.8, 0.35, 0.85))


## Re-tiles each painted arm with the six squares the rules need, cut from the
## arm's own painted tiles (its middle line, so no painted markings repeat), on
## the painted grout. Home columns and starts then glow in their seat's colour,
## like lit glass in the brass, and safe squares get a brass star.
func _draw_arms() -> void:
	var s := _surface
	var grout: Color = _theme.get("grout", Color("#2e2216"))
	for x in 15:
		for y in 15:
			var cell := Vector2i(x, y)
			var arm := _arm_of(cell)
			if arm == "":
				continue
			var rect := _arm_rect(cell, arm)
			s.draw_rect(rect, grout)
			s.draw_texture_rect_region(_image, rect.grow(-rect.size.x * 0.05), _arm_source(cell, arm))
	var track := BoardLayout.track()
	for color in PlayerColors.CLASSIC:
		var tint := seat_color(color)
		var cells: Array = BoardLayout.HOME[color].duplicate()
		cells.append(track[LudoBoard.entry_square(color)])
		for cell: Vector2i in cells:
			var rect := _arm_rect(cell, _arm_of(cell)).grow(-_cell() * 0.12)
			Textures.draw_at(s, Textures.soft(), rect.get_center(), rect.size * 0.75, Color(tint, 0.55))
			Smooth.rounded_rect(s, rect, rect.size.x * 0.18, Color(tint, 0.42), 2.0, Color(tint.lightened(0.45), 0.9))
	for square in track.size():
		if LudoBoard.is_safe_square(square) and not _is_entry(square):
			var at := _arm_rect(track[square], _arm_of(track[square])).get_center()
			Smooth.polygon(s, Smooth.star(at + Vector2(0, _cell() * 0.04), _cell() * 0.28), Color(0, 0, 0, 0.4))
			Smooth.polygon(s, Smooth.star(at, _cell() * 0.28), Color("#e8b85a"))
			Smooth.polygon(s, Smooth.star(at, _cell() * 0.14), Color("#fff0c0"))


## Which arm a cell belongs to ("left", "right", "top", "bottom"), or "".
static func _arm_of(cell: Vector2i) -> String:
	if cell.y >= 6 and cell.y <= 8:
		if cell.x <= 5:
			return "left"
		if cell.x >= 9:
			return "right"
	if cell.x >= 6 and cell.x <= 8:
		if cell.y <= 5:
			return "top"
		if cell.y >= 9:
			return "bottom"
	return ""


## A cell of an arm on screen, from that arm's own maps (no blending), so the
## squares tile edge to edge.
func _arm_rect(cell: Vector2i, arm: String) -> Rect2:
	var side := arm == "left" or arm == "right"
	var xs: Array = _theme.get("h_x" if side else "v_x", _theme.grid_x)
	var ys: Array = _theme.get("h_y" if side else "v_y", _theme.grid_y)
	var a := _from_image(Vector2(_piece(cell.x, xs), _piece(cell.y, ys)))
	var b := _from_image(Vector2(_piece(cell.x + 1, xs), _piece(cell.y + 1, ys)))
	return Rect2(a, b - a)


## The painted tile a cell is cut from: its arm's middle line, the tile at the
## same fraction of the way along from the outer end.
func _arm_source(cell: Vector2i, arm: String) -> Rect2:
	var spec: Dictionary = _theme.arms[arm]
	var strip: Rect2 = spec.rect
	var count: int = spec.cells
	var along: int = {"left": cell.x, "right": 14 - cell.x, "top": cell.y, "bottom": 14 - cell.y}[arm]
	var k := int(round(along * (count - 1) / 5.0))
	if spec.get("flip", false):
		k = count - 1 - k
	var source := strip
	if arm == "left" or arm == "right":
		source.size.x = strip.size.x / count
		source.position.x += source.size.x * k
	else:
		source.size.y = strip.size.y / count
		source.position.y += source.size.y * k
	return source.grow(-minf(source.size.x, source.size.y) * 0.08)


## Squares where the art painted a piece: each is covered with a clean square
## cut from elsewhere in the same picture (theme `covers`: [cell, source cell]).
func _draw_covers() -> void:
	for pair: Array in _theme.get("covers", []):
		var rect := _cell_rect(pair[0])
		_surface.draw_texture_rect_region(_image, rect, _cell_source(pair[1]))


## The pieces the art painted in the yards fade into a soft haze of the yard's
## colour (theme `ghosts`: seat -> haze colour), so the real pieces standing in
## those sockets are the ones that read.
func _draw_ghosts() -> void:
	var ghosts: Dictionary = _theme.get("ghosts", {})
	var size: Vector2 = _theme.get("ghost_size", Vector2(48, 76)) * _scale()
	for seat: String in ghosts:
		for socket: Vector2 in _theme.sockets[seat]:
			var center := _from_image(socket) - Vector2(0, size.y * 0.42)
			Textures.draw_at(_surface, Textures.soft(), center, size * 0.85, Color(ghosts[seat], 0.92))
			Textures.draw_at(_surface, Textures.soft(), center, size * 0.6, Color(ghosts[seat], 0.85))


## Any cell's rectangle in the picture, and on screen. Up-down arm cells use
## the v maps; everything else (side arms, and the corners, whose painted rows
## run on from the side arms') uses the h maps.
func _cell_source(cell: Vector2i) -> Rect2:
	var arm := _arm_of(cell)
	var updown := arm == "top" or arm == "bottom"
	var xs: Array = _theme.get("v_x" if updown else "h_x", _theme.grid_x)
	var ys: Array = _theme.get("v_y" if updown else "h_y", _theme.grid_y)
	var a := Vector2(_piece(cell.x, xs), _piece(cell.y, ys))
	var b := Vector2(_piece(cell.x + 1, xs), _piece(cell.y + 1, ys))
	return Rect2(a, b - a)


func _cell_rect(cell: Vector2i) -> Rect2:
	var source := _cell_source(cell)
	return Rect2(_from_image(source.position), source.size * _scale())


## Decides once which seat squares need repainting, by comparing each one's
## painted colour (its middle, in the picture) with its seat's colour. The
## clean tile is the theme's chosen plain square.
func _plan_fixes() -> void:
	var picture := _image.get_image()
	# Phones may hold the picture compressed; reading pixels needs it plain.
	if picture.is_compressed():
		picture.decompress()
	var track := BoardLayout.track()
	_plain_tile = _source(_theme.plain_tile)
	for color in PlayerColors.CLASSIC:
		var target := seat_color(color)
		var cells: Array = [track[LudoBoard.entry_square(color)]]
		cells.append_array(BoardLayout.HOME[color])
		for cell: Vector2i in cells:
			var c := _painted(picture, cell)
			var hue := absf(c.h - target.h)
			# Only squares painted clearly in another colour; pale ones (under the
			# centre's triangles) are left alone.
			if c.s > 0.3 and minf(hue, 1.0 - hue) > 0.08:
				_fixes[cell] = target.lightened(0.08)


## The middle of a square in the picture (its painted face, inside the grout).
func _source(cell: Vector2i) -> Rect2:
	var a := Vector2(_piece(cell.x, _theme.grid_x), _piece(cell.y, _theme.grid_y))
	var b := Vector2(_piece(cell.x + 1, _theme.grid_x), _piece(cell.y + 1, _theme.grid_y))
	return Rect2(a, b - a).grow(-(b.x - a.x) * 0.14)


## A square's average painted colour.
func _painted(picture: Image, cell: Vector2i) -> Color:
	var r := Rect2i(_source(cell))
	var sum := Color(0, 0, 0, 0)
	var n := 0
	for y in range(r.position.y, r.end.y, 2):
		for x in range(r.position.x, r.end.x, 2):
			sum += picture.get_pixel(x, y)
			n += 1
	return sum / maxf(1.0, n)


# ---------- the pawn layer ----------

## The seat on turn: its painted platform glows and a bright ring breathes on
## it. Painted chimneys puff steam that drifts up and fades.
func _draw_turn_glow(pulse: float) -> void:
	_draw_caustics()
	_draw_steam()
	_draw_bubbles()
	_draw_turn_ring(pulse)


func _draw_steam() -> void:
	var k := _scale()
	for i in _theme.get("steam", []).size():
		var source: Vector2 = _theme.steam[i]
		for p in 7:
			var t := fposmod(_time / 3.2 + p / 7.0 + i * 0.37, 1.0)
			var drift := Vector2(sin(t * 4.0 + i + p) * 10.0 + t * 26.0, -t * 150.0) * k
			var radius := (6.0 + t * 30.0) * k
			Textures.draw_at(_tokens, Textures.soft(), _from_image(source) + drift, radius, Color(0.92, 0.92, 0.95, 0.42 * sin(t * PI)))


## Underwater light: soft bright patches drifting slowly over the picture,
## like sunlight through waves (theme `caustics`).
func _draw_caustics() -> void:
	if not _theme.get("caustics", false):
		return
	var picture := Vector2(_image.get_size())
	for i in 9:
		var t := _time * (0.05 + 0.012 * i) + i * 1.7
		var p := Vector2(0.5 + 0.42 * sin(t * 1.3 + i), 0.45 + 0.35 * sin(t * 0.9 + i * 2.1)) * picture
		var radius := (90.0 + 40.0 * sin(t * 2.0 + i)) * _scale()
		var shimmer := 0.07 + 0.05 * sin(_time * (1.4 + i * 0.2) + i)
		Textures.draw_at(_tokens, Textures.soft(), _from_image(p), Vector2(radius * 1.6, radius), Color(0.75, 1.0, 1.0, shimmer))


## Bubbles rising and wobbling from the sockets and reef (theme `bubbles`).
func _draw_bubbles() -> void:
	var k := _scale()
	var sources: Array = _theme.get("bubbles", [])
	for i in sources.size():
		var source: Vector2 = sources[i]
		for p in 5:
			var t := fposmod(_time / 4.0 + p / 5.0 + i * 0.29, 1.0)
			var at := _from_image(source) + Vector2(sin(t * 9.0 + i + p) * 6.0, -t * 240.0) * k
			var r := (2.5 + p % 3 * 1.5 + t * 2.0) * k
			var fade := sin(t * PI)
			Smooth.ring(_tokens, at, r, maxf(1.0, r * 0.28), Color(0.85, 1.0, 1.0, 0.75 * fade))
			Smooth.circle(_tokens, at - Vector2(r, r) * 0.35, r * 0.3, Color(1, 1, 1, 0.8 * fade))


func _draw_turn_ring(pulse: float) -> void:
	if active_color == "" or not _theme.yards.has(active_color):
		return
	var yard: Array = _theme.yards[active_color]
	var center := _from_image(yard[0])
	var radii: Vector2 = yard[1] * _scale()
	var tint := seat_color(active_color).lightened(0.3)
	Textures.draw_at(_tokens, Textures.soft(), center, radii * (1.7 + 0.15 * pulse), Color(tint, 0.45 + 0.25 * pulse))
	_tokens.draw_set_transform(center, 0.0, Vector2(1.0, radii.y / radii.x))
	Smooth.ring(_tokens, Vector2.ZERO, radii.x * 1.04, maxf(2.0, radii.x * 0.06), Color(1, 1, 1, 0.55 + 0.4 * pulse))
	_tokens.draw_set_transform(Vector2.ZERO)


## A glossy pawn standing on its spot, with its shadow on the board; pawns
## that can move float a little in an amber ring.
func _draw_coin(piece: Piece, base: Vector2, scale: float, pulse: float) -> void:
	var art: Texture2D = _pawns.get(piece.color)
	if art == null:
		super._draw_coin(piece, base, scale, pulse)
		return
	var cell := _cell()
	var playable := _playable.has(piece)
	var lift: float = _lift.get(piece.id, 0.0) * cell * 0.5
	if playable:
		lift += cell * (0.14 + 0.05 * pulse)
	var squash: float = _squash.get(piece.id, 0.0)
	var height := clampf(lift / (cell * 1.2), 0.0, 1.0)
	var width: float = cell * 1.3 * scale * _theme.get("piece_scale", 1.0)
	if playable:
		_tokens.draw_set_transform(base, 0.0, Vector2(1.0, 0.62))
		Smooth.ring(_tokens, Vector2.ZERO, width * (0.62 + 0.05 * pulse), maxf(2.5, cell * 0.09), Color(Palette.GOLD, 0.7 + 0.3 * pulse))
		_tokens.draw_set_transform(Vector2.ZERO)
	Textures.draw_at(_tokens, Textures.soft(), base + Vector2(0, cell * 0.06), Vector2(width * (0.5 - 0.15 * height), width * (0.24 - 0.08 * height)), Color(0, 0, 0, 0.55 - 0.25 * height))
	var aspect := float(art.get_height()) / art.get_width()
	var size := Vector2(width * (1.0 + 0.12 * squash), width * aspect * (1.0 - 0.12 * squash))
	# `piece_anchor` is how far up the picture the piece's foot is (squat
	# pieces stand on their middle, so they sit in the painted sockets).
	_tokens.draw_texture_rect(art, Rect2(base - Vector2(size.x / 2.0, size.y * _theme.get("piece_anchor", 0.92) + lift), size), false)
