class_name Achievements
extends RefCounted
## Milestones (data/achievements.json): each watches one number about the
## player ("solved", "streak"...) and unlocks once it reaches its goal. Some
## dress the pandas in a new outfit. Unlocks are saved and mirrored through
## the AchievementSync port (Google Play Games later).
##
## The numbers come from the `metrics` callable the composition root gives,
## plus two counters kept here (challenge wins, Zen solves). The data file
## and the save are both checked: unknown metrics and odd values are dropped.

## Newly unlocked: [{"id", "name", "detail", "outfit"}].
signal unlocked(entries: Array)

const KEY := "achievements"
const METRICS := ["solved", "perfect", "three_star", "streak", "restored", "techniques", "friends", "challenge_wins", "zen"]
## The counters this class keeps itself.
const COUNTERS := ["challenge_wins", "zen"]
const MAX_ACHIEVEMENTS := 64
const MAX_GOAL := 100_000
## The outfit everyone starts with.
const START_OUTFIT := "village"

var _list: Array[Dictionary] = []
var _store: KeyValueStore
var _clock: Clock
var _sync: AchievementSync
var _metrics: Callable
var _unlocked := {}  # id -> unix time
var _counters := {}
var _unseen: Array = []


## `metrics() -> Dictionary` gives the current numbers (missing ones count as 0).
func _init(entries: Array[Dictionary], store: KeyValueStore, clock: Clock, sync: AchievementSync, metrics: Callable) -> void:
	_list = entries
	_store = store
	_clock = clock
	_sync = sync
	_metrics = metrics
	var saved := store.load_dict(KEY)
	var ids := {}
	for entry in _list:
		ids[entry.id] = true
	var unlocked_saved: Variant = saved.get("unlocked")
	if unlocked_saved is Dictionary:
		for id: Variant in unlocked_saved:
			if id is String and ids.has(id):
				_unlocked[id] = SafeRead.int_in(unlocked_saved, id, 0, 0, 1 << 40)
	var counters_saved: Variant = saved.get("counters")
	for counter: String in COUNTERS:
		_counters[counter] = SafeRead.int_in(counters_saved if counters_saved is Dictionary else {}, counter, 0, 0, MAX_GOAL)
	var unseen_saved: Variant = saved.get("unseen")
	if unseen_saved is Array:
		for id: Variant in unseen_saved:
			if id is String and _unlocked.has(id) and not _unseen.has(id) and _unseen.size() < MAX_ACHIEVEMENTS:
				_unseen.append(id)


## Every achievement in the data file that passes the checks, in file order.
static func list_from(data: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var entries: Variant = data.get("achievements")
	if not entries is Array:
		return out
	var seen := {}
	for entry: Variant in entries:
		if out.size() >= MAX_ACHIEVEMENTS:
			break
		if not entry is Dictionary:
			continue
		var id := SafeRead.text(entry, "id", "", 32)
		var metric := SafeRead.one_of(entry, "metric", METRICS, "")
		var goal := SafeRead.int_in(entry, "goal", 0, 0, MAX_GOAL)
		var outfit := SafeRead.text(entry, "outfit", "", 32)
		if not id.is_valid_identifier() or seen.has(id) or metric == "" or goal < 1 or (outfit != "" and not outfit.is_valid_identifier()):
			continue
		seen[id] = true
		out.append({"id": id, "name": SafeRead.text(entry, "name", id, 40), "detail": SafeRead.text(entry, "detail", "", 120), "metric": metric, "goal": goal, "outfit": outfit})
	return out


func list() -> Array[Dictionary]:
	return _list


func is_unlocked(id: String) -> bool:
	return _unlocked.has(id)


func unlocked_count() -> int:
	return _unlocked.size()


## How far along an achievement is (capped at its goal).
func progress_of(entry: Dictionary) -> int:
	return mini(_value(_numbers(), entry.metric), entry.goal)


## The outfits the player may wear: the starting one plus every unlocked one.
func outfits() -> Array[String]:
	var out: Array[String] = [START_OUTFIT]
	for entry in _list:
		if entry.outfit != "" and _unlocked.has(entry.id) and not out.has(entry.outfit):
			out.append(entry.outfit)
	return out


## The achievement that unlocks an outfit, or {}.
func unlocker_of(outfit: String) -> Dictionary:
	for entry in _list:
		if entry.outfit == outfit:
			return entry
	return {}


## Adds one to a counter kept here ("challenge_wins", "zen"), then checks.
func bump(counter: String) -> void:
	if not COUNTERS.has(counter):
		return
	_counters[counter] = mini(int(_counters[counter]) + 1, MAX_GOAL)
	_save()
	check()


## Unlocks everything whose goal is reached. Returns the new ones.
func check() -> Array:
	var numbers := _numbers()
	var fresh: Array = []
	for entry in _list:
		if not _unlocked.has(entry.id) and _value(numbers, entry.metric) >= entry.goal:
			_unlocked[entry.id] = _clock.now_unix()
			_unseen.append(entry.id)
			fresh.append(entry)
			_sync.unlock(entry.id)
	if not fresh.is_empty():
		_save()
		unlocked.emit(fresh)
	return fresh


## Unlocks not yet shown to the player; showing them clears the list.
func take_unseen() -> Array:
	var out: Array = []
	for entry in _list:
		if _unseen.has(entry.id):
			out.append(entry)
	if not _unseen.is_empty():
		_unseen.clear()
		_save()
	return out


func _numbers() -> Dictionary:
	var numbers: Variant = _metrics.call() if _metrics.is_valid() else {}
	var out: Dictionary = numbers.duplicate() if numbers is Dictionary else {}
	for counter: String in COUNTERS:
		out[counter] = _counters[counter]
	return out


static func _value(numbers: Dictionary, metric: String) -> int:
	var value: Variant = numbers.get(metric, 0)
	return clampi(int(value), 0, MAX_GOAL) if value is int or value is float else 0


func _save() -> void:
	_store.save_dict(KEY, {"unlocked": _unlocked, "counters": _counters, "unseen": _unseen})
