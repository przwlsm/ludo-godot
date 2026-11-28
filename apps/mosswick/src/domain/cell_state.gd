class_name CellState
## What a cell holds. The player cycles EMPTY -> MARK (a moss leaf: "no piece
## here") -> PIECE -> EMPTY (spec §2).

const EMPTY := 0
const MARK := 1
const PIECE := 2
## Not part of the board: a cell outside a shaped board's outline. Never
## changes, never holds a piece, and no deduction looks at it.
const OFF := 3


## The next state when the player taps a cell.
static func cycled(state: int) -> int:
	return (state + 1) % 3
