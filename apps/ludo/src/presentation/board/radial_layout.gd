class_name RadialLayout
## Where things sit on the round table for 5 to 8 seats, in grid units (a
## square grid of `grid(count)` cells, (0, 0) top-left). Drawing only: the rules
## never read this file. A port of the reference app's radialLayout.ts.
##
## Seat s has an arm pointing out from the centre at `arm_angle(s)`, clockwise
## from straight up. Each arm is three cells wide: the home lane runs down its
## middle, and the shared track runs in along one side and out along the next
## arm's facing side. A seat's yard is the wedge between its arm and the next.

## Half the width of an arm (three cells) plus a hairline gap, in cells.
const ARM_HALF_WIDTH := 1.6


## The hub radius: arms of 7 and 8 seats must start further out to fit.
static func inner(count: int) -> float:
	return 3.0 if count <= 6 else (4.2 if count == 7 else 4.8)


static func shift(count: int) -> float:
	return inner(count) - 3.0


static func grid(count: int) -> float:
	return 19.0 + 2.0 * shift(count)


static func center(count: int) -> Vector2:
	var c := (grid(count) - 1.0) / 2.0 + 0.5
	return Vector2(c, c)


static func arm_angle(seat: float, count: int) -> float:
	return -PI / 2.0 + seat * TAU / count


## A point on seat `seat`'s arm, `radius` cells out and `side` cells across
## (positive is towards the next seat, clockwise).
static func point(seat: float, count: int, radius: float, side := 0.0) -> Vector2:
	var angle := arm_angle(seat, count)
	var out := Vector2(cos(angle), sin(angle))
	var across := Vector2(-sin(angle), cos(angle))
	return center(count) + out * radius + across * side


static var _tracks := {}


## The shared track's cells, in square order: [position, arm angle] pairs.
static func track(count: int) -> Array:
	if _tracks.has(count):
		return _tracks[count]
	var d := shift(count)
	var cells := []
	for seat in count:
		var next := (seat + 1) % count
		for r in [7, 6, 5, 4, 3]:
			cells.append([point(seat, count, r + d, 1), arm_angle(seat, count)])
		for r in [3, 4, 5, 6, 7, 8]:
			cells.append([point(next, count, r + d, -1), arm_angle(next, count)])
		cells.append([point(next, count, 8 + d), arm_angle(next, count)])
		cells.append([point(next, count, 8 + d, 1), arm_angle(next, count)])
	_tracks[count] = cells
	return cells


static func seat_of(color: String) -> int:
	return PlayerColors.ALL.find(color)


## The home lane's five cells for `color`, from the track inwards.
static func home(color: String, count: int) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for r in [7, 6, 5, 4, 3]:
		out.append(point(seat_of(color), count, r + shift(count)))
	return out


static func yard_center(color: String, count: int) -> Vector2:
	return point(seat_of(color) + 0.5, count, 6.3 + shift(count))


## The wedge between `color`'s arm and the next: apex near the hub, base at
## the arms' outer ends.
static func yard_triangle(color: String, count: int) -> PackedVector2Array:
	var seat := seat_of(color)
	var d := shift(count)
	var apex_radius := ARM_HALF_WIDTH / sin(PI / count) + 0.15
	return PackedVector2Array([
		point(seat + 0.5, count, apex_radius),
		point(seat, count, 8.5 + d, ARM_HALF_WIDTH),
		point(seat + 1, count, 8.5 + d, -ARM_HALF_WIDTH),
	])


## Centre of the spot a coin occupies, in grid units.
static func point_for(color: String, progress: int, slot: int, count: int) -> Vector2:
	var seat := seat_of(color)
	if progress == Piece.YARD:
		var c := yard_center(color, count)
		return c + Vector2((slot % 2 - 0.5) * 1.35, (slot / 2 - 0.5) * 1.35)
	if progress == LudoBoard.finish_progress(count):
		var f := point(seat, count, 1.4 + shift(count) * 0.4)
		return f + Vector2((slot % 2 - 0.5) * 0.5, (slot / 2 - 0.5) * 0.5)
	var square := LudoBoard.track_square(color, progress, count)
	if square >= 0:
		return track(count)[square][0]
	return home(color, count)[LudoBoard.home_step(progress, count) - 1]
