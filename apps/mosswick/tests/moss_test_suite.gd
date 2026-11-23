class_name MossTestSuite
extends TestSuite
## Mosswick helpers: a small hand-made puzzle and quick board builders.

## 5×5, one piece per unit. Solution: (0,1) (1,3) (2,0) (3,2) (4,4).
const REGIONS := "aabbb" + "aabbe" + "cadde" + "ccdde" + "ccdee"
const SOLUTION := [1, 8, 10, 17, 24]


func small_puzzle(with_solution := true) -> Puzzle:
	var regions := PackedInt32Array()
	for i in REGIONS.length():
		regions.append(REGIONS.unicode_at(i) - 97)
	return Puzzle.new(5, 1, regions, PackedInt32Array(SOLUTION) if with_solution else PackedInt32Array())


## A board with pieces and leaves at the given cells.
func board(puzzle: Puzzle, pieces: Array, marks := []) -> BoardState:
	var changes := {}
	for cell: int in marks:
		changes[cell] = CellState.MARK
	for cell: int in pieces:
		changes[cell] = CellState.PIECE
	return BoardState.new(puzzle).with_cells(changes)


func cells(values: Array) -> PackedInt32Array:
	var out := PackedInt32Array(values)
	out.sort()
	return out


func sorted(values: PackedInt32Array) -> PackedInt32Array:
	var out := values.duplicate()
	out.sort()
	return out
