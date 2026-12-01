class_name Journeys
extends RefCounted
## Journeys: finishing every level of every area completes a journey, earns
## acorns and a finisher badge (BADGES). The player may then start the next
## journey: the areas' levels start over, shown turned and mirrored (a
## different look each journey), while the restored village, perks,
## achievements and badges all stay. Saved on the device; a journey counts
## once, and only when every area really is solved.

signal changed

const KEY := "journeys"
## Finisher badges: [journeys finished, id, name].
const BADGES := [
	[1, "bronze", "Bronze Finisher"],
	[2, "silver", "Silver Finisher"],
	[3, "gold", "Gold Finisher"],
	[5, "platinum", "Platinum Finisher"],
	[10, "legend", "Mosswick Legend"],
]
const MAX_JOURNEYS := 1000

var _store: KeyValueStore
var _progress: Progress
var _wallet: Wallet
var _acorns := 0
## The areas, in order, and how many levels each has: [[pool, count], ...].
var _areas: Array = []
var _done := 0  # journeys finished
var _lap := 1  # the journey being played (1 = the first)


func _init(store: KeyValueStore, progress: Progress, wallet: Wallet, acorns: int) -> void:
	_store = store
	_progress = progress
	_wallet = wallet
	_acorns = acorns
	var saved := store.load_dict(KEY)
	_done = SafeRead.int_in(saved, "done", 0, 0, MAX_JOURNEYS)
	# The journey played is never past the next unfinished one.
	_lap = clampi(SafeRead.int_in(saved, "lap", 1, 1, MAX_JOURNEYS), 1, _done + 1)


## The areas that make a journey, with their level counts.
func set_areas(areas: Array) -> void:
	_areas = areas


func finished_count() -> int:
	return _done


## The journey being played: 1, 2, 3...
func lap() -> int:
	return _lap


## How this journey turns the boards (Puzzle.transformed): the first as made,
## then a different turn or mirror each journey.
func turn() -> int:
	return (_lap - 1) % 8


## True when every level of every area is solved in this journey.
func all_solved() -> bool:
	if _areas.is_empty():
		return false
	for area: Array in _areas:
		if int(area[1]) <= 0 or _progress.solved_count(area[0]) < int(area[1]):
			return false
	return true


## True when this journey is solved but not yet counted (the celebration is due).
func can_finish() -> bool:
	return all_solved() and _done < _lap


## Counts this journey once: pays its acorns. Returns the badge it earned
## ([count, id, name]), or [] when none is new (or nothing was due).
func finish() -> Array:
	if not can_finish():
		return []
	_done = _lap
	if _acorns > 0:
		_wallet.earn_acorns(_acorns)
	_save()
	for badge: Array in BADGES:
		if badge[0] == _done:
			return badge
	return []


## True when the next journey may begin (this one is finished).
func can_start_next() -> bool:
	return _done >= _lap


## Begins the next journey: the areas' levels start over.
func start_next() -> bool:
	if not can_start_next() or _lap >= MAX_JOURNEYS:
		return false
	_lap += 1
	var pools := PackedStringArray()
	for area: Array in _areas:
		pools.append(area[0])
	_progress.reset_pools(pools)
	_save()
	return true


func has_badge(id: String) -> bool:
	for badge: Array in BADGES:
		if badge[1] == id:
			return _done >= badge[0]
	return false


## The next badge to earn ([count, id, name]), or [] when all are earned.
func next_badge() -> Array:
	for badge: Array in BADGES:
		if _done < badge[0]:
			return badge
	return []


func _save() -> void:
	_store.save_dict(KEY, {"done": _done, "lap": _lap})
	changed.emit()
