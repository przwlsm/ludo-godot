class_name BoardLayout
## Where things sit on the classic 15 x 15 board, in grid units (1 unit = 1 cell,
## (0, 0) = top-left corner). Drawing only: the rules never read this file.
## Supports the four classic seats.

const GRID := 15

## Home column cells per colour, from the track towards the centre.
const HOME := {
	"RED": [Vector2i(1, 7), Vector2i(2, 7), Vector2i(3, 7), Vector2i(4, 7), Vector2i(5, 7)],
	"GREEN": [Vector2i(7, 1), Vector2i(7, 2), Vector2i(7, 3), Vector2i(7, 4), Vector2i(7, 5)],
	"YELLOW": [Vector2i(13, 7), Vector2i(12, 7), Vector2i(11, 7), Vector2i(10, 7), Vector2i(9, 7)],
	"BLUE": [Vector2i(7, 13), Vector2i(7, 12), Vector2i(7, 11), Vector2i(7, 10), Vector2i(7, 9)],
}

## Top-left cell of each colour's 6 x 6 yard.
const YARD_ORIGIN := {
	"RED": Vector2i(0, 0),
	"GREEN": Vector2i(9, 0),
	"YELLOW": Vector2i(9, 9),
	"BLUE": Vector2i(0, 9),
}

## Coin spots inside a yard, relative to its origin.
const YARD_SLOTS := [Vector2(2, 2), Vector2(4, 2), Vector2(2, 4), Vector2(4, 4)]

## Where finished coins rest, inside each colour's centre triangle.
const FINISH := {
	"RED": Vector2(6.7, 7.5),
	"GREEN": Vector2(7.5, 6.7),
	"YELLOW": Vector2(8.3, 7.5),
	"BLUE": Vector2(7.5, 8.3),
}

## Centre triangle corners per colour.
const CENTER_TRIANGLES := {
	"RED": [Vector2(6, 6), Vector2(6, 9), Vector2(7.5, 7.5)],
	"GREEN": [Vector2(6, 6), Vector2(9, 6), Vector2(7.5, 7.5)],
	"YELLOW": [Vector2(9, 6), Vector2(9, 9), Vector2(7.5, 7.5)],
	"BLUE": [Vector2(6, 9), Vector2(9, 9), Vector2(7.5, 7.5)],
}

static var _track: Array[Vector2i] = []


## The 52 shared-track cells, clockwise from Red's entry square.
## Index i is LudoBoard square i.
static func track() -> Array[Vector2i]:
	if _track.is_empty():
		_track = _build_track()
	return _track


## Centre of the spot a coin occupies, in grid units.
static func point_for(color: String, progress: int, slot: int, player_count: int = 4) -> Vector2:
	if progress == Piece.YARD:
		return Vector2(YARD_ORIGIN[color]) + YARD_SLOTS[slot]
	var square := LudoBoard.track_square(color, progress, player_count)
	if square >= 0:
		return cell_center(track()[square])
	var step := LudoBoard.home_step(progress, player_count)
	if step > 0:
		return cell_center(HOME[color][step - 1])
	return FINISH[color]


static func cell_center(cell: Vector2i) -> Vector2:
	return Vector2(cell) + Vector2(0.5, 0.5)


## Slot (0 to 3) a coin uses in its yard, from its id ("RED-2" -> 2).
static func slot_of(piece: Piece) -> int:
	return int(piece.id.get_slice("-", 1))


static func _build_track() -> Array[Vector2i]:
	var t: Array[Vector2i] = []
	for c in range(1, 6):
		t.append(Vector2i(c, 6))
	for r in range(5, -1, -1):
		t.append(Vector2i(6, r))
	t.append(Vector2i(7, 0))
	t.append(Vector2i(8, 0))
	for r in range(1, 6):
		t.append(Vector2i(8, r))
	for c in range(9, 15):
		t.append(Vector2i(c, 6))
	t.append(Vector2i(14, 7))
	t.append(Vector2i(14, 8))
	for c in range(13, 8, -1):
		t.append(Vector2i(c, 8))
	for r in range(9, 15):
		t.append(Vector2i(8, r))
	t.append(Vector2i(7, 14))
	t.append(Vector2i(6, 14))
	for r in range(13, 8, -1):
		t.append(Vector2i(6, r))
	for c in range(5, -1, -1):
		t.append(Vector2i(c, 8))
	t.append(Vector2i(0, 7))
	t.append(Vector2i(0, 6))
	return t
