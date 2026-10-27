class_name PlayerColors
## Seat colours, in seat order around the table.

const CLASSIC := ["RED", "GREEN", "YELLOW", "BLUE"]
## Seats five to eight only appear on bigger tables.
const ALL := ["RED", "GREEN", "YELLOW", "BLUE", "PURPLE", "ORANGE", "PINK", "CYAN"]


## Seating for a table size. Two players sit opposite each other, as on a physical board.
static func seat_colors(count: int) -> Array[String]:
	var out: Array[String] = []
	if count == 2:
		out.assign(["RED", "YELLOW"])
	else:
		out.assign(ALL.slice(0, count))
	return out
