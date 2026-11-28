class_name BoardState
extends RefCounted
## The player's (or the solver's) marks and pieces on one puzzle. Immutable:
## every change returns a new BoardState.

var puzzle: Puzzle
var cells: PackedByteArray


func _init(p_puzzle: Puzzle, p_cells := PackedByteArray()) -> void:
	puzzle = p_puzzle
	if p_cells.is_empty():
		p_cells.resize(p_puzzle.cell_count())
		p_cells.fill(CellState.EMPTY)
	if p_puzzle.is_shaped():
		# Cells outside the outline are OFF whatever was passed in.
		for cell in p_puzzle.cell_count():
			if not p_puzzle.is_on(cell) and p_cells[cell] != CellState.OFF:
				p_cells = p_cells.duplicate()
				for other in p_puzzle.cell_count():
					if not p_puzzle.is_on(other):
						p_cells[other] = CellState.OFF
				break
	cells = p_cells


func at(cell: int) -> int:
	return cells[cell]


func is_empty(cell: int) -> bool:
	return cells[cell] == CellState.EMPTY


func is_piece(cell: int) -> bool:
	return cells[cell] == CellState.PIECE


func with_cell(cell: int, state: int) -> BoardState:
	var next := cells.duplicate()
	next[cell] = state
	return BoardState.new(puzzle, next)


## Several cells at once: {cell: state}.
func with_cells(changes: Dictionary) -> BoardState:
	var next := cells.duplicate()
	for cell: int in changes:
		next[cell] = changes[cell]
	return BoardState.new(puzzle, next)


func pieces() -> PackedInt32Array:
	return cells_in(CellState.PIECE)


func cells_in(state: int) -> PackedInt32Array:
	var found := PackedInt32Array()
	for cell in cells.size():
		if cells[cell] == state:
			found.append(cell)
	return found


func count(unit: PuzzleUnit, state: int) -> int:
	var n := 0
	for cell in unit.cells:
		if cells[cell] == state:
			n += 1
	return n


func empties(unit: PuzzleUnit) -> PackedInt32Array:
	var found := PackedInt32Array()
	for cell in unit.cells:
		if cells[cell] == CellState.EMPTY:
			found.append(cell)
	return found


## Pieces this unit still needs.
func need(unit: PuzzleUnit) -> int:
	return puzzle.k - count(unit, CellState.PIECE)


func equals(other: BoardState) -> bool:
	return other != null and other.puzzle == puzzle and other.cells == cells
