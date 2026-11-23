class_name PuzzleGenerator
extends RefCounted
## Builds unique, logic-solvable puzzles (spec §3.3). Runs at build time in
## tools/generate_bank.gd, never during play.
##   1. Place a random valid solution.
##   2. Grow one region from each piece by weighted random flood fill.
##   3. While a second solution exists, move a border cell that the rival
##      solution uses into a neighbouring region.
##   4. Grade with the human solver; reject guessing or the wrong band.
## Supports K = 1. K = 2 regions need paired seeds and come with Observatory.

const MAX_FIX_MOVES := 160
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var _random: RandomProvider
var _grader: DifficultyGrader


func _init(random: RandomProvider, grader: DifficultyGrader) -> void:
	_random = random
	_grader = grader


## A graded puzzle whose band is within [min_band, max_band], or null after
## `attempts` tries.
func generate(size: int, min_band: int, max_band: int, attempts := 30) -> Puzzle:
	if size < PuzzleCodec.MIN_SIZE or size > PuzzleCodec.MAX_SIZE:
		return null
	for attempt in attempts:
		var solution := _random_solution(size)
		if solution.is_empty():
			continue
		var regions := _grow_regions(size, solution)
		var unique := _make_unique(Puzzle.new(size, 1, regions, solution))
		if unique == null:
			continue
		var graded := _grader.grade(unique)
		if graded != null and graded.band >= min_band and graded.band <= max_band:
			return graded
	return null


# ---------- 1. solution ----------

func _random_solution(size: int) -> PackedInt32Array:
	var columns := PackedInt32Array()
	columns.resize(size)
	var used := PackedByteArray()
	used.resize(size)
	return _solution_rows(size, 0, columns, used)


func _solution_rows(size: int, row: int, columns: PackedInt32Array, used: PackedByteArray) -> PackedInt32Array:
	if row == size:
		var cells := PackedInt32Array()
		for r in size:
			cells.append(r * size + columns[r])
		cells.sort()
		return cells
	for c in _shuffled(range(size)):
		if used[c] or (row > 0 and absi(columns[row - 1] - c) <= 1):
			continue
		used[c] = 1
		columns[row] = c
		var done := _solution_rows(size, row + 1, columns, used)
		if not done.is_empty():
			return done
		used[c] = 0
	return PackedInt32Array()


# ---------- 2. regions ----------

## Each piece seeds a region. Smaller regions grow first, so shapes stay even
## and no region is a single cell (a free giveaway) unless the board is tiny.
func _grow_regions(size: int, solution: PackedInt32Array) -> PackedInt32Array:
	var regions := PackedInt32Array()
	regions.resize(size * size)
	regions.fill(-1)
	var sizes := PackedInt32Array()
	sizes.resize(size)
	for i in solution.size():
		regions[solution[i]] = i
		sizes[i] = 1
	var left := size * size - size
	while left > 0:
		var options := []  # [region, cell]
		var weights := PackedInt32Array()
		for cell in size * size:
			if regions[cell] != -1:
				continue
			for region in _adjacent_regions(size, regions, cell):
				options.append([region, cell])
				weights.append(maxi(1, size * 2 - sizes[region]) * maxi(1, size * 2 - sizes[region]))
		var pick: Array = options[_weighted(weights)]
		regions[pick[1]] = pick[0]
		sizes[pick[0]] += 1
		left -= 1
	return regions


# ---------- 3. uniqueness ----------

func _make_unique(puzzle: Puzzle) -> Puzzle:
	var regions := puzzle.regions.duplicate()
	var size := puzzle.size
	for move in MAX_FIX_MOVES:
		var candidate := Puzzle.new(size, 1, regions, puzzle.solution)
		var found := SolutionCounter.new(candidate).solutions(2)
		if found.size() == 1:
			return candidate
		if found.is_empty():
			return null
		var rival: PackedInt32Array = found[0] if found[0] != puzzle.solution else found[1]
		if not _move_rival_cell(size, regions, puzzle, rival):
			return null
	return null


## Moves one rival-solution cell into a touching region, keeping its old
## region connected. Returns false when no such move exists.
func _move_rival_cell(size: int, regions: PackedInt32Array, puzzle: Puzzle, rival: PackedInt32Array) -> bool:
	var cells := _shuffled(Array(rival))
	for cell: int in cells:
		if puzzle.is_solution_cell(cell):
			continue
		var targets := _shuffled(_adjacent_regions(size, regions, cell))
		for region: int in targets:
			if region != regions[cell] and _stays_connected(size, regions, cell):
				regions[cell] = region
				return true
	return false


func _stays_connected(size: int, regions: PackedInt32Array, removed: int) -> bool:
	var region := regions[removed]
	var members := []
	for cell in size * size:
		if regions[cell] == region and cell != removed:
			members.append(cell)
	if members.is_empty():
		return false
	var seen := {members[0]: true}
	var queue: Array = [members[0]]
	while not queue.is_empty():
		var cell: int = queue.pop_back()
		for next in _orthogonal(size, cell):
			if next != removed and regions[next] == region and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen.size() == members.size()


# ---------- helpers ----------

func _adjacent_regions(size: int, regions: PackedInt32Array, cell: int) -> Array:
	var found := []
	for next in _orthogonal(size, cell):
		var region := regions[next]
		if region != -1 and not found.has(region):
			found.append(region)
	return found


func _orthogonal(size: int, cell: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	var at := Vector2i(cell % size, cell / size)
	for d: Vector2i in DIRS:
		var p: Vector2i = at + d
		if p.x >= 0 and p.x < size and p.y >= 0 and p.y < size:
			out.append(p.y * size + p.x)
	return out


func _shuffled(items: Array) -> Array:
	var copy := items.duplicate()
	for i in range(copy.size() - 1, 0, -1):
		var j := _random.next_int(0, i)
		var swap = copy[i]
		copy[i] = copy[j]
		copy[j] = swap
	return copy


func _weighted(weights: PackedInt32Array) -> int:
	var total := 0
	for w in weights:
		total += w
	var roll := _random.next_int(0, total - 1)
	for i in weights.size():
		roll -= weights[i]
		if roll < 0:
			return i
	return weights.size() - 1
