class_name Puzzle
extends RefCounted
## One puzzle: an N×N grid split into N regions. Every row, column and region
## holds K pieces, and no two pieces touch, not even diagonally (spec §2).
## Cells are numbered row by row: index = row * size + column. Immutable.
##
## A shaped board (a heart, a leaf...) switches some cells off: their region
## is OFF, and they belong to no row, column or region and touch nothing, so
## the rules and the solver never see them.

const OFF := -1

var size: int
var k: int
## Region id (0 .. size-1) of every cell, or OFF outside a shaped board.
var regions: PackedInt32Array
## The piece cells of the unique solution, sorted. Empty while generating.
var solution: PackedInt32Array
## Difficulty from the grader (spec §3.4): band 1 Easy .. 4 Expert, and the score inside it.
var band := 0
var score := 0

var _units: Array[PuzzleUnit] = []
var _unit_of_cell: Array = []  # per cell: [row unit, column unit, region unit]
var _neighbours: Array[PackedInt32Array] = []
var _in_solution := {}


func _init(p_size: int, p_k: int, p_regions: PackedInt32Array, p_solution := PackedInt32Array()) -> void:
	assert(p_regions.size() == p_size * p_size, "regions must have size*size entries")
	size = p_size
	k = p_k
	regions = p_regions.duplicate()
	solution = p_solution.duplicate()
	solution.sort()
	for cell in solution:
		_in_solution[cell] = true
	_build_units()
	_build_neighbours()


func cell_count() -> int:
	return size * size


func index(row: int, column: int) -> int:
	return row * size + column


func row_of(cell: int) -> int:
	return cell / size


func column_of(cell: int) -> int:
	return cell % size


func region_of(cell: int) -> int:
	return regions[cell]


## True when the cell is part of the board (always, unless it is shaped).
func is_on(cell: int) -> bool:
	return cell >= 0 and cell < regions.size() and regions[cell] != OFF


## True when some cells are switched off.
func is_shaped() -> bool:
	return regions.has(OFF)


## All rows, then all columns, then all regions.
func units() -> Array[PuzzleUnit]:
	return _units


func rows() -> Array[PuzzleUnit]:
	return _units.slice(0, size)


func columns() -> Array[PuzzleUnit]:
	return _units.slice(size, size * 2)


func region_units() -> Array[PuzzleUnit]:
	return _units.slice(size * 2, size * 3)


## The row, column and region that contain a cell.
func units_of(cell: int) -> Array:
	return _unit_of_cell[cell]


## The up to eight cells touching a cell.
func neighbours(cell: int) -> PackedInt32Array:
	return _neighbours[cell]


func touches(a: int, b: int) -> bool:
	return a != b and absi(row_of(a) - row_of(b)) <= 1 and absi(column_of(a) - column_of(b)) <= 1


func has_solution() -> bool:
	return not solution.is_empty()


func is_solution_cell(cell: int) -> bool:
	return _in_solution.has(cell)


## The same grid with a solution and grade attached.
func with_solution(cells: PackedInt32Array) -> Puzzle:
	var next := Puzzle.new(size, k, regions, cells)
	next.band = band
	next.score = score
	return next


## The same puzzle turned or mirrored: `turn` 0 is as it is, 1-3 turn it a
## quarter at a time, 4-7 mirror it first. Every rule is symmetric, so it
## keeps its one solution and its grade; it just looks new.
func transformed(turn: int) -> Puzzle:
	turn = posmod(turn, 8)
	if turn == 0:
		return self
	var cells := PackedInt32Array()
	cells.resize(cell_count())
	var moved := PackedInt32Array()
	for cell in cell_count():
		var to := _moved(cell, turn)
		cells[to] = regions[cell]
	for cell in solution:
		moved.append(_moved(cell, turn))
	var next := Puzzle.new(size, k, cells, moved)
	next.band = band
	next.score = score
	return next


func _moved(cell: int, turn: int) -> int:
	var r := row_of(cell)
	var c := column_of(cell)
	var last := size - 1
	if turn >= 4:
		c = last - c  # mirror first
	for i in turn % 4:
		var was_r := r
		r = c
		c = last - was_r  # a quarter turn clockwise
	return index(r, c)


func with_grade(p_band: int, p_score: int) -> Puzzle:
	var next := Puzzle.new(size, k, regions, solution)
	next.band = p_band
	next.score = p_score
	return next


func _build_units() -> void:
	var region_cells: Array[PackedInt32Array] = []
	region_cells.resize(size)
	for r in size:
		region_cells[r] = PackedInt32Array()
	for cell in cell_count():
		if is_on(cell):
			region_cells[regions[cell]].append(cell)
	for r in size:
		var cells := PackedInt32Array()
		for c in size:
			if is_on(index(r, c)):
				cells.append(index(r, c))
		_units.append(PuzzleUnit.new(PuzzleUnit.ROW, r, cells))
	for c in size:
		var cells := PackedInt32Array()
		for r in size:
			if is_on(index(r, c)):
				cells.append(index(r, c))
		_units.append(PuzzleUnit.new(PuzzleUnit.COLUMN, c, cells))
	for r in size:
		_units.append(PuzzleUnit.new(PuzzleUnit.REGION, r, region_cells[r]))
	_unit_of_cell.resize(cell_count())
	for cell in cell_count():
		_unit_of_cell[cell] = [_units[row_of(cell)], _units[size + column_of(cell)], _units[size * 2 + regions[cell]]] if is_on(cell) else []


func _build_neighbours() -> void:
	for cell in cell_count():
		var found := PackedInt32Array()
		if not is_on(cell):
			_neighbours.append(found)  # an OFF cell touches nothing
			continue
		var row := row_of(cell)
		var column := column_of(cell)
		for dr in [-1, 0, 1]:
			for dc in [-1, 0, 1]:
				var r: int = row + dr
				var c: int = column + dc
				if (dr != 0 or dc != 0) and r >= 0 and r < size and c >= 0 and c < size and is_on(index(r, c)):
					found.append(index(r, c))
		_neighbours.append(found)
