class_name PuzzleCodec
## The puzzle bank line format (spec §3.5): size|k|band|score|regions|solution
##   regions:  size*size letters, a = region 0, "." = a cell outside a shaped board
##   solution: comma-separated cell indexes
## Bank files are data from outside the code, so decode() checks everything
## and returns null for any line that is not a valid, solved puzzle.

const MIN_SIZE := 4
const MAX_SIZE := 10
const MAX_K := 2
const MAX_SCORE := 1_000_000
const FIRST := 97  # "a"
const OFF_LETTER := "."


static func encode(puzzle: Puzzle) -> String:
	var letters := PackedStringArray()
	for region in puzzle.regions:
		letters.append(OFF_LETTER if region == Puzzle.OFF else char(FIRST + region))
	var cells := PackedStringArray()
	for cell in puzzle.solution:
		cells.append(str(cell))
	return "%d|%d|%d|%d|%s|%s" % [puzzle.size, puzzle.k, puzzle.band, puzzle.score, "".join(letters), ",".join(cells)]


static func decode(line: String) -> Puzzle:
	var parts := line.strip_edges().split("|")
	if parts.size() != 6:
		return null
	for i in 4:
		if not parts[i].is_valid_int():
			return null
	var size := parts[0].to_int()
	var k := parts[1].to_int()
	var band := parts[2].to_int()
	var score := parts[3].to_int()
	if size < MIN_SIZE or size > MAX_SIZE or k < 1 or k > MAX_K or band < 0 or band > 4 or score < 0 or score > MAX_SCORE:
		return null
	# K pieces per row with no two touching need at least 2K-1 columns.
	if 2 * k - 1 > size:
		return null
	var regions := _regions(parts[4], size)
	var solution := _solution(parts[5], size, k)
	if regions.is_empty() or solution.is_empty():
		return null
	for cell in solution:
		if regions[cell] == Puzzle.OFF:
			return null  # a piece outside the outline
	if regions.has(Puzzle.OFF) and not BoardShape.is_playable(BoardShape.mask_of(regions), size, k):
		return null
	var puzzle := Puzzle.new(size, k, regions, solution)
	var board := BoardState.new(puzzle)
	for cell in solution:
		board = board.with_cell(cell, CellState.PIECE)
	if not Rules.is_solved(board):
		return null
	puzzle.band = band
	puzzle.score = score
	return puzzle


## Region ids, or empty when a letter is out of range or a region is missing.
static func _regions(text: String, size: int) -> PackedInt32Array:
	if text.length() != size * size:
		return PackedInt32Array()
	var regions := PackedInt32Array()
	var seen := {}
	for i in text.length():
		if text[i] == OFF_LETTER:
			regions.append(Puzzle.OFF)
			continue
		var id := text.unicode_at(i) - FIRST
		if id < 0 or id >= size:
			return PackedInt32Array()
		regions.append(id)
		seen[id] = true
	return regions if seen.size() == size else PackedInt32Array()


## Piece cells, or empty when the count is wrong, a cell repeats or is out of range.
static func _solution(text: String, size: int, k: int) -> PackedInt32Array:
	var parts := text.split(",")
	if parts.size() != size * k:
		return PackedInt32Array()
	var cells := PackedInt32Array()
	var seen := {}
	for part in parts:
		if not part.is_valid_int():
			return PackedInt32Array()
		var cell := part.to_int()
		if cell < 0 or cell >= size * size or seen.has(cell):
			return PackedInt32Array()
		seen[cell] = true
		cells.append(cell)
	return cells
