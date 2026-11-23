class_name Progress
extends RefCounted
## Which campaign levels are solved, and which perfectly, per pool.

signal changed

const KEY := "progress"
const MAX_LEVELS := 100_000

var _store: KeyValueStore
var _solved := {}  # pool -> {level: true}
var _perfect := {}  # pool -> {level: true}


func _init(store: KeyValueStore) -> void:
	_store = store
	var saved := store.load_dict(KEY)
	_solved = _read_sets(saved.get("solved"))
	_perfect = _read_sets(saved.get("perfect"))


func is_solved(pool: String, level: int) -> bool:
	return _solved.get(pool, {}).has(level)


func is_perfect(pool: String, level: int) -> bool:
	return _perfect.get(pool, {}).has(level)


func solved_count(pool: String) -> int:
	return _solved.get(pool, {}).size()


## The first unsolved level, so a player always resumes where they left off.
func next_level(pool: String, level_count: int) -> int:
	for level in level_count:
		if not is_solved(pool, level):
			return level
	return maxi(0, level_count - 1)


## Records a solve. Returns true the first time this level is solved.
func record(pool: String, level: int, perfect: bool) -> bool:
	if level < 0 or level >= MAX_LEVELS or not _valid_pool(pool):
		return false
	var first := not is_solved(pool, level)
	_solved.get_or_add(pool, {})[level] = true
	if perfect:
		_perfect.get_or_add(pool, {})[level] = true
	_save()
	return first


func _save() -> void:
	_store.save_dict(KEY, {"solved": _write_sets(_solved), "perfect": _write_sets(_perfect)})
	changed.emit()


func _read_sets(value: Variant) -> Dictionary:
	var sets := {}
	if not value is Dictionary:
		return sets
	for pool: Variant in value:
		if pool is String and _valid_pool(pool):
			var levels := {}
			for level in SafeRead.int_list(value, pool, 0, MAX_LEVELS - 1, MAX_LEVELS):
				levels[level] = true
			sets[pool] = levels
	return sets


func _write_sets(sets: Dictionary) -> Dictionary:
	var out := {}
	for pool: String in sets:
		var levels: Array = sets[pool].keys()
		levels.sort()
		out[pool] = levels
	return out


func _valid_pool(pool: String) -> bool:
	return pool.length() > 0 and pool.length() <= 32 and pool.is_valid_identifier()
