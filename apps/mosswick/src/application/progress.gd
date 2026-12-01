class_name Progress
extends RefCounted
## Which campaign levels are solved, which perfectly, and the most stars
## (1..3) each has earned, per pool.

signal changed

const KEY := "progress"
const MAX_LEVELS := 100_000

var _store: KeyValueStore
var _solved := {}  # pool -> {level: true}
var _perfect := {}  # pool -> {level: true}
var _stars := {}  # pool -> {level: 1..3}
var _best := {}  # pool -> {level: seconds}


func _init(store: KeyValueStore) -> void:
	_store = store
	var saved := store.load_dict(KEY)
	_solved = _read_sets(saved.get("solved"))
	_perfect = _read_sets(saved.get("perfect"))
	_stars = _read_stars(saved.get("stars"))
	_best = _read_levels(saved.get("best"), 1, 86400)


func is_solved(pool: String, level: int) -> bool:
	return _solved.get(pool, {}).has(level)


func is_perfect(pool: String, level: int) -> bool:
	return _perfect.get(pool, {}).has(level)


## The most stars a level has earned: at least 1 once solved, 2 once perfect.
func stars(pool: String, level: int) -> int:
	if not is_solved(pool, level):
		return 0
	return maxi(int(_stars.get(pool, {}).get(level, 0)), 2 if is_perfect(pool, level) else 1)


## How many levels in all pools have every star.
func three_star_count() -> int:
	var count := 0
	for pool: String in _solved:
		for level: int in _solved[pool]:
			if stars(pool, level) >= 3:
				count += 1
	return count


## Every perfect solve in all pools.
func perfect_count() -> int:
	var count := 0
	for pool: String in _perfect:
		count += _perfect[pool].size()
	return count


## Every solve in all pools.
func total_solved() -> int:
	var count := 0
	for pool: String in _solved:
		count += _solved[pool].size()
	return count


func solved_count(pool: String) -> int:
	return _solved.get(pool, {}).size()


## The first unsolved level, so a player always resumes where they left off.
func next_level(pool: String, level_count: int) -> int:
	for level in level_count:
		if not is_solved(pool, level):
			return level
	return maxi(0, level_count - 1)


## The fastest solve of a level in seconds, or 0 when none was timed.
func best_time(pool: String, level: int) -> int:
	return int(_best.get(pool, {}).get(level, 0))


## Keeps `seconds` when it beats the level's best. Returns the best before.
func record_time(pool: String, level: int, seconds: int) -> int:
	var before := best_time(pool, level)
	if seconds <= 0 or seconds > 86400 or level < 0 or level >= MAX_LEVELS or not _valid_pool(pool):
		return before
	if before == 0 or seconds < before:
		_best.get_or_add(pool, {})[level] = seconds
		_save()
	return before


## Records a solve (keeping the best stars). Returns true the first time
## this level is solved.
func record(pool: String, level: int, perfect: bool, star_count := 0) -> bool:
	if level < 0 or level >= MAX_LEVELS or not _valid_pool(pool):
		return false
	var first := not is_solved(pool, level)
	_solved.get_or_add(pool, {})[level] = true
	if perfect:
		_perfect.get_or_add(pool, {})[level] = true
	if star_count > int(_stars.get(pool, {}).get(level, 0)):
		_stars.get_or_add(pool, {})[level] = clampi(star_count, 1, 3)
	_save()
	return first


## Forgets these pools' levels (solved, perfect, stars, best times), for a
## new journey through them. Other pools are untouched.
func reset_pools(pools: PackedStringArray) -> void:
	for pool in pools:
		_solved.erase(pool)
		_perfect.erase(pool)
		_stars.erase(pool)
		_best.erase(pool)
	_save()


func _save() -> void:
	var stars_out := _write_levels(_stars)
	_store.save_dict(KEY, {"solved": _write_sets(_solved), "perfect": _write_sets(_perfect), "stars": stars_out, "best": _write_levels(_best)})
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


## {pool: {"level": stars}}, keeping only sane levels and 1..3 stars.
func _read_stars(value: Variant) -> Dictionary:
	return _read_levels(value, 1, 3)


## {pool: {"level": number}} as saved, keeping sane levels and numbers in range.
func _read_levels(value: Variant, low: int, high: int) -> Dictionary:
	var out := {}
	if not value is Dictionary:
		return out
	for pool: Variant in value:
		var levels: Variant = value[pool]
		if not pool is String or not _valid_pool(pool) or not levels is Dictionary or levels.size() > MAX_LEVELS:
			continue
		var kept := {}
		for key: Variant in levels:
			if key is String and key.is_valid_int() and key.length() <= 6:
				var level: int = key.to_int()
				var number := SafeRead.int_in(levels, key, 0, 0, high)
				if level >= 0 and level < MAX_LEVELS and number >= low:
					kept[level] = number
		out[pool] = kept
	return out


func _write_levels(numbers: Dictionary) -> Dictionary:
	var out := {}
	for pool: String in numbers:
		var levels := {}
		for level: int in numbers[pool]:
			levels[str(level)] = numbers[pool][level]
		out[pool] = levels
	return out


func _write_sets(sets: Dictionary) -> Dictionary:
	var out := {}
	for pool: String in sets:
		var levels: Array = sets[pool].keys()
		levels.sort()
		out[pool] = levels
	return out


func _valid_pool(pool: String) -> bool:
	return pool.length() > 0 and pool.length() <= 32 and pool.is_valid_identifier()
