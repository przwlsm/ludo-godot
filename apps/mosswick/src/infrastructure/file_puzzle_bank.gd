class_name FilePuzzleBank
extends PuzzleBank
## Reads pools from res://data/puzzles/<pool>.txt, one PuzzleCodec line per
## level. A pool's lines are read once; each puzzle is decoded the first time
## it is asked for (the daily pool has hundreds and needs one a day). A line
## that fails validation gives null, never a trusted puzzle.

const DIR := "res://data/puzzles"
const MAX_FILE_BYTES := 8 * 1024 * 1024

var _dir: String
var _lines := {}  # pool -> PackedStringArray
var _decoded := {}  # pool -> {level: Puzzle}


func _init(dir := DIR) -> void:
	_dir = dir


func level_count(pool: String) -> int:
	return _load(pool).size()


func puzzle(pool: String, level: int) -> Puzzle:
	var lines := _load(pool)
	if level < 0 or level >= lines.size():
		return null
	var cache: Dictionary = _decoded.get_or_add(pool, {})
	if cache.has(level):
		return cache[level]
	var decoded := PuzzleCodec.decode(lines[level])
	if decoded == null:
		push_warning("%s level %d is not a valid puzzle" % [pool, level])
	cache[level] = decoded
	return decoded


func _load(pool: String) -> PackedStringArray:
	if _lines.has(pool):
		return _lines[pool]
	var lines := PackedStringArray()
	# Pool names come from code, but keep them to plain names so no path tricks reach the file system.
	if pool.is_valid_identifier():
		var file := FileAccess.open("%s/%s.txt" % [_dir, pool], FileAccess.READ)
		if file != null and file.get_length() <= MAX_FILE_BYTES:
			while not file.eof_reached():
				var line := file.get_line().strip_edges()
				if not line.is_empty() and not line.begins_with("#"):
					lines.append(line)
	_lines[pool] = lines
	return lines
