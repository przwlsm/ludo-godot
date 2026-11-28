class_name SolutionCounter
extends RefCounted
## Backtracking search for solutions, row by row, that stops at a limit
## (spec §3.2). The generator uses it to prove a puzzle has exactly one.
## Columns and regions are capped at K, and N rows of K pieces fill them all,
## so only "a region is finished by its last row" needs checking.

var _puzzle: Puzzle
var _n: int
var _k: int
var _limit: int
var _column_count: PackedInt32Array
var _region_count: PackedInt32Array
var _regions_ending: Array[PackedInt32Array] = []  # per row: regions whose last row it is
var _pieces := PackedInt32Array()
var _found: Array[PackedInt32Array] = []


func _init(puzzle: Puzzle) -> void:
	_puzzle = puzzle
	_n = puzzle.size
	_k = puzzle.k
	var last_row := PackedInt32Array()
	last_row.resize(_n)
	for cell in puzzle.cell_count():
		if puzzle.is_on(cell):
			last_row[puzzle.regions[cell]] = maxi(last_row[puzzle.regions[cell]], puzzle.row_of(cell))
	for r in _n:
		_regions_ending.append(PackedInt32Array())
	for region in _n:
		_regions_ending[last_row[region]].append(region)


## How many solutions, stopping once `limit` are found.
static func count(puzzle: Puzzle, limit := 2) -> int:
	return SolutionCounter.new(puzzle).solutions(limit).size()


## Up to `limit` solutions, each as sorted piece cells.
func solutions(limit := 2) -> Array[PackedInt32Array]:
	_limit = maxi(1, limit)
	_found.clear()
	_pieces.clear()
	_column_count = PackedInt32Array()
	_column_count.resize(_n)
	_region_count = PackedInt32Array()
	_region_count.resize(_n)
	_row(0, 0)
	return _found


func _row(r: int, previous_mask: int) -> void:
	if r == _n:
		var solution := _pieces.duplicate()
		solution.sort()
		_found.append(solution)
		return
	_place(r, 0, _k, previous_mask, 0)


func _place(r: int, start: int, left: int, previous_mask: int, row_mask: int) -> void:
	if _found.size() >= _limit:
		return
	if left == 0:
		for region in _regions_ending[r]:
			if _region_count[region] != _k:
				return
		_row(r + 1, row_mask)
		return
	for c in range(start, _n):
		if _n - c < left:
			return
		var bit := 1 << c
		if previous_mask & (bit | (bit << 1) | (bit >> 1)):
			continue
		if row_mask & (bit >> 1):
			continue
		var region := _puzzle.regions[r * _n + c]
		if region == Puzzle.OFF or _column_count[c] >= _k or _region_count[region] >= _k:
			continue
		_column_count[c] += 1
		_region_count[region] += 1
		_pieces.append(r * _n + c)
		_place(r, c + 2, left - 1, previous_mask, row_mask | bit)
		_pieces.remove_at(_pieces.size() - 1)
		_column_count[c] -= 1
		_region_count[region] -= 1
		if _found.size() >= _limit:
			return
