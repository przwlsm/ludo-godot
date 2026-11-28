class_name PuzzleGenerator
extends RefCounted
## Builds unique, logic-solvable puzzles (spec §3.3). Runs at build time in
## tools/generate_bank.gd, never during play.
##   1. Place a random valid solution (K pieces per row and column).
##   2. Group the pieces K at a time (nearest first), join each group with a
##      short path, then grow the regions by weighted random flood fill.
##   3. While a second solution exists, move a border cell that the rival
##      solution uses into a neighbouring region.
##   4. Grade with the human solver; reject guessing or the wrong band.
## A shaped board passes a mask: pieces and regions stay inside its outline,
## and the cells outside it end up OFF.

const MAX_FIX_MOVES := 160
## Cap on backtracking steps when placing a solution, so a dead end is
## abandoned for a fresh attempt instead of searched for a long time.
const MAX_SOLUTION_STEPS := 4000
const DIRS := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

var _random: RandomProvider
var _grader: DifficultyGrader
var _steps := 0
var _mask := PackedByteArray()  # empty: the whole grid
var _row_index := 0  # the row _row_choices is filling


func _init(random: RandomProvider, grader: DifficultyGrader) -> void:
	_random = random
	_grader = grader


## A graded puzzle whose band is within [min_band, max_band], or null after
## `attempts` tries. `mask` (1 = on) shapes the board; empty for a square.
func generate(size: int, min_band: int, max_band: int, attempts := 30, k := 1, mask := PackedByteArray()) -> Puzzle:
	if size < PuzzleCodec.MIN_SIZE or size > PuzzleCodec.MAX_SIZE or k < 1 or k > PuzzleCodec.MAX_K or 2 * k - 1 > size:
		return null
	if not mask.is_empty() and not BoardShape.is_playable(mask, size, k):
		return null
	_mask = mask
	for attempt in attempts:
		var solution := _random_solution(size, k)
		if solution.is_empty():
			continue
		var regions := _grow_regions(size, solution, k)
		if regions.is_empty():
			continue
		var unique := _make_unique(Puzzle.new(size, k, regions, solution))
		if unique == null:
			continue
		var graded := _grader.grade(unique)
		if graded != null and graded.band >= min_band and graded.band <= max_band:
			return graded
	return null


# ---------- 1. solution ----------

func _random_solution(size: int, k: int) -> PackedInt32Array:
	var rows: Array[PackedInt32Array] = []
	var used := PackedInt32Array()
	used.resize(size)
	_steps = 0
	if not _solution_rows(size, k, rows, used):
		return PackedInt32Array()
	var cells := PackedInt32Array()
	for r in size:
		for c in rows[r]:
			cells.append(r * size + c)
	cells.sort()
	return cells


## Fills `rows` with K columns per row: no two in a row side by side, none
## touching the row above, and no column used more than K times.
func _solution_rows(size: int, k: int, rows: Array[PackedInt32Array], used: PackedInt32Array) -> bool:
	if rows.size() == size:
		return true
	_steps += 1
	if _steps > MAX_SOLUTION_STEPS:
		return false
	var above: PackedInt32Array = rows.back() if not rows.is_empty() else PackedInt32Array()
	_row_index = rows.size()
	for choice in _row_choices(size, k, above, used):
		for c in choice:
			used[c] += 1
		rows.append(choice)
		if _solution_rows(size, k, rows, used):
			return true
		rows.pop_back()
		for c in choice:
			used[c] -= 1
	return false


## Every allowed set of K columns for the next row, in random order.
func _row_choices(size: int, k: int, above: PackedInt32Array, used: PackedInt32Array) -> Array[PackedInt32Array]:
	var free := PackedInt32Array()
	for c in size:
		if used[c] >= k or _off(_row_index * size + c):
			continue
		var touches := false
		for a in above:
			if absi(a - c) <= 1:
				touches = true
				break
		if not touches:
			free.append(c)
	var all: Array[PackedInt32Array] = []
	_combos(free, k, 0, PackedInt32Array(), all)
	var shuffled: Array[PackedInt32Array] = []
	for i: int in _shuffled(range(all.size())):
		shuffled.append(all[i])
	return shuffled


func _combos(free: PackedInt32Array, k: int, start: int, picked: PackedInt32Array, out: Array[PackedInt32Array]) -> void:
	if picked.size() == k:
		out.append(picked.duplicate())
		return
	for i in range(start, free.size()):
		if not picked.is_empty() and free[i] - picked[picked.size() - 1] <= 1:
			continue
		picked.append(free[i])
		_combos(free, k, i + 1, picked, out)
		picked.resize(picked.size() - 1)


# ---------- 2. regions ----------

## Each group of K pieces seeds a region (joined by a short path when K > 1).
## Smaller regions grow first, so shapes stay even and no region is a single
## cell (a free giveaway) unless the board is tiny. Empty when a path can not
## be laid.
func _grow_regions(size: int, solution: PackedInt32Array, k: int) -> PackedInt32Array:
	var regions := PackedInt32Array()
	regions.resize(size * size)
	regions.fill(-1)
	var sizes := PackedInt32Array()
	sizes.resize(size)
	var groups := _groups(size, solution, k)
	for i in groups.size():
		for cell in groups[i]:
			regions[cell] = i
			sizes[i] += 1
	for i in groups.size():
		for j in range(1, groups[i].size()):
			var path := _path(size, regions, groups[i][j - 1], groups[i][j], i)
			if path.is_empty():
				return PackedInt32Array()
			for cell in path:
				if regions[cell] == -1:
					regions[cell] = i
					sizes[i] += 1
	var left := 0
	for cell in size * size:
		if regions[cell] == -1 and not _off(cell):
			left += 1
	while left > 0:
		var options := []  # [region, cell]
		var weights := PackedInt32Array()
		for cell in size * size:
			if regions[cell] != -1 or _off(cell):
				continue
			for region in _adjacent_regions(size, regions, cell):
				options.append([region, cell])
				weights.append(maxi(1, size * 2 - sizes[region]) * maxi(1, size * 2 - sizes[region]))
		var pick: Array = options[_weighted(weights)]
		regions[pick[1]] = pick[0]
		sizes[pick[0]] += 1
		left -= 1
	return regions


## The solution cells in groups of K, each with its nearest free partners.
func _groups(size: int, solution: PackedInt32Array, k: int) -> Array[PackedInt32Array]:
	var groups: Array[PackedInt32Array] = []
	if k == 1:
		for cell in solution:
			groups.append(PackedInt32Array([cell]))
		return groups
	var left := _shuffled(Array(solution))
	while not left.is_empty():
		var group := PackedInt32Array([left.pop_back()])
		while group.size() < k and not left.is_empty():
			var best := 0
			for i in left.size():
				if _distance(size, group[0], left[i]) < _distance(size, group[0], left[best]):
					best = i
			group.append(left[best])
			left.remove_at(best)
		groups.append(group)
	return groups


func _distance(size: int, a: int, b: int) -> int:
	return absi(a % size - b % size) + absi(a / size - b / size)


## A shortest orthogonal path from `from` to `to` through free cells or cells
## already in `region`, never through another region's piece. Empty if none.
func _path(size: int, regions: PackedInt32Array, from: int, to: int, region: int) -> PackedInt32Array:
	var came := {from: -1}
	var queue: Array[int] = [from]
	var head := 0
	while head < queue.size():
		var cell: int = queue[head]
		head += 1
		if cell == to:
			var path := PackedInt32Array()
			while cell != -1:
				path.append(cell)
				cell = came[cell]
			return path
		for next: int in _shuffled(Array(_orthogonal(size, cell))):
			if came.has(next) or _off(next):
				continue
			if regions[next] != -1 and regions[next] != region:
				continue
			came[next] = cell
			queue.append(next)
	return PackedInt32Array()


# ---------- 3. uniqueness ----------

func _make_unique(puzzle: Puzzle) -> Puzzle:
	var regions := puzzle.regions.duplicate()
	var size := puzzle.size
	for move in MAX_FIX_MOVES:
		var candidate := Puzzle.new(size, puzzle.k, regions, puzzle.solution)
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


## True when the cell is outside the shaped board being built.
func _off(cell: int) -> bool:
	return not _mask.is_empty() and _mask[cell] == 0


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
