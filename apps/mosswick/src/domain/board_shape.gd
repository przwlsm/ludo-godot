class_name BoardShape
extends RefCounted
## The outline of a shaped board (a heart, a leaf, a diamond...): which cells
## of the N×N grid are part of the board. Shapes are data (data/shapes.json),
## so a shape is only used when it can hold a fair puzzle: every row and
## column has room for its K pieces, and the board is all one piece.

var id: String
var name: String
var size: int
## 1 for a cell on the board, 0 for a cell outside the outline.
var mask: PackedByteArray


## The shape drawn by `rows` ("#" on, "." off), or null when it isn't one
## the game can use for K pieces per line.
static func from_rows(p_id: String, p_name: String, rows: Array, k := 1) -> BoardShape:
	var n := rows.size()
	if n < PuzzleCodec.MIN_SIZE or n > PuzzleCodec.MAX_SIZE:
		return null
	var cells := PackedByteArray()
	for row: Variant in rows:
		if not row is String or row.length() != n:
			return null
		for i in n:
			match row[i]:
				"#":
					cells.append(1)
				".":
					cells.append(0)
				_:
					return null
	if not is_playable(cells, n, k):
		return null
	var shape := BoardShape.new()
	shape.id = p_id
	shape.name = p_name
	shape.size = n
	shape.mask = cells
	return shape


## Shapes from data: [{"id", "name", "rows": [...]}]; unusable ones are dropped.
static func list_from(data: Variant, k := 1) -> Array[BoardShape]:
	var out: Array[BoardShape] = []
	var entries: Variant = data.get("shapes") if data is Dictionary else null
	if not entries is Array:
		return out
	for entry: Variant in entries:
		if entry is Dictionary and entry.get("rows") is Array:
			var shape := from_rows(SafeRead.text(entry, "id", "", 32), SafeRead.text(entry, "name", "", 48), entry.rows, k)
			if shape != null and shape.id != "":
				out.append(shape)
	return out


func is_on(cell: int) -> bool:
	return mask[cell] == 1


## The mask of a region list: 1 where a cell has a region, 0 where it is OFF.
static func mask_of(regions: PackedInt32Array) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(regions.size())
	for cell in regions.size():
		out[cell] = 0 if regions[cell] == Puzzle.OFF else 1
	return out


## True when the mask can hold K pieces per row and column with none
## touching (each line needs 2K-1 cells that are on), and its cells are all
## joined side by side (so regions can grow across it).
static func is_playable(cells: PackedByteArray, n: int, k: int) -> bool:
	if cells.size() != n * n:
		return false
	for line in n:
		var in_row := 0
		var in_column := 0
		for i in n:
			in_row += cells[line * n + i]
			in_column += cells[i * n + line]
		if in_row < 2 * k - 1 or in_column < 2 * k - 1:
			return false
	var first := cells.find(1)
	if first < 0:
		return false
	var seen := {first: true}
	var queue: Array[int] = [first]
	while not queue.is_empty():
		var cell: int = queue.pop_back()
		var r := cell / n
		var c := cell % n
		for next: int in [cell - n if r > 0 else -1, cell + n if r < n - 1 else -1, cell - 1 if c > 0 else -1, cell + 1 if c < n - 1 else -1]:
			if next >= 0 and cells[next] == 1 and not seen.has(next):
				seen[next] = true
				queue.append(next)
	return seen.size() == cells.count(1)
