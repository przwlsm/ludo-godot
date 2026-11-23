class_name CellState
## What a cell holds. The player cycles EMPTY -> MARK (a moss leaf: "no piece
## here") -> PIECE -> EMPTY (spec §2).

const EMPTY := 0
const MARK := 1
const PIECE := 2


## The next state when the player taps a cell.
static func cycled(state: int) -> int:
	return (state + 1) % 3
