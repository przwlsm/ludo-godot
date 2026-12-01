class_name Achievements
extends RefCounted
## Badges (data/achievements.json, the Trophy Cabinet): each watches one
## number about the player ("solved", "streak"...) and unlocks once it reaches
## its goal. Each has a tier (bronze to celestial), a category, an icon and a
## unit for its count; some dress the Mosscaps in a new outfit. Unlocks are
## saved with their time and mirrored through the AchievementSync port
## (Google Play Games later).
##
## The numbers come from the `metrics` callable the composition root gives,
## plus counters kept here (challenge wins, Zen solves, and what
## `record_solve` notes: fast solves, seasons, dailies) and "badges", the
## number already earned. The data file and the save are both checked:
## unknown metrics and odd values are dropped.

## Newly unlocked: [{"id", "name", "detail", "outfit"}].
signal unlocked(entries: Array)

const KEY := "achievements"
const METRICS := [
	"solved", "perfect", "three_star", "streak", "restored", "techniques", "friends", "lantern_garden", "districts", "outfits",
	"challenge_wins", "zen", "fast", "one_breath", "autumn", "winter", "dailies", "badges",
]
## The counters this class keeps itself.
const COUNTERS := ["challenge_wins", "zen", "fast", "one_breath", "autumn", "winter", "dailies"]
const TIERS := ["bronze", "silver", "gold", "celestial"]
const CATEGORIES := ["streaks", "puzzles", "mastery", "village", "seasons"]
## A solve this quick (seconds) counts for "one_breath".
const ONE_BREATH := 60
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
		var icon := SafeRead.text(entry, "icon", "star", 24)
		if not id.is_valid_identifier() or seen.has(id) or metric == "" or goal < 1 or (outfit != "" and not outfit.is_valid_identifier()):
			continue
		seen[id] = true
		out.append({
			"id": id, "name": SafeRead.text(entry, "name", id, 40), "detail": SafeRead.text(entry, "detail", "", 120),
			"metric": metric, "goal": goal, "outfit": outfit,
			"unit": SafeRead.text(entry, "unit", "", 16), "tier": SafeRead.one_of(entry, "tier", TIERS, "bronze"),
			"category": SafeRead.one_of(entry, "category", CATEGORIES, "puzzles"),
			"icon": icon if icon.is_valid_identifier() else "star", "wide": SafeRead.bool_of(entry, "wide", false),
		})
	return out


func list() -> Array[Dictionary]:
	return _list


func is_unlocked(id: String) -> bool:
	return _unlocked.has(id)


func unlocked_count() -> int:
	return _unlocked.size()


## When a badge was earned (unix seconds), or 0.
func unlocked_at(id: String) -> int:
	return int(_unlocked.get(id, 0))


## Badges not yet earned, nearest to done first (by share of the goal).
func closest(count: int) -> Array[Dictionary]:
	var numbers := _numbers()
	var open: Array[Dictionary] = []
	for entry in _list:
		if not _unlocked.has(entry.id):
			open.append(entry)
	open.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(_value(numbers, a.metric)) / a.goal > float(_value(numbers, b.metric)) / b.goal)
	return open.slice(0, maxi(0, count))


## Notes one finished puzzle for the counters that watch how it was solved:
## under par, in one breath, the season (`month` 1-12, local), a daily one.
func record_solve(seconds: int, par: int, month: int, daily: bool) -> void:
	if seconds > 0 and par > 0 and seconds <= par:
		_add("fast")
	if seconds > 0 and seconds < ONE_BREATH:
		_add("one_breath")
	if month >= 9 and month <= 11:
		_add("autumn")
	elif month == 12 or month == 1 or month == 2:
		_add("winter")
	if daily:
		_add("dailies")
	_save()
	check()


func _add(counter: String) -> void:
	_counters[counter] = mini(int(_counters[counter]) + 1, MAX_GOAL)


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
	_add(counter)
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
	out["badges"] = _unlocked.size()
	return out


static func _value(numbers: Dictionary, metric: String) -> int:
	var value: Variant = numbers.get(metric, 0)
	return clampi(int(value), 0, MAX_GOAL) if value is int or value is float else 0


func _save() -> void:
	_store.save_dict(KEY, {"unlocked": _unlocked, "counters": _counters, "unseen": _unseen})
