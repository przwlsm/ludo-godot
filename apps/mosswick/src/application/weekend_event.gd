class_name WeekendEvent
extends RefCounted
## Weekend Garden: every Saturday and Sunday, three shaped-board puzzles
## (Easy, Medium, Hard) in that weekend's shape, from the "shapes" pool.
## Weekends take the pool three puzzles at a time, so a year of weekends are
## all new puzzles. Solving all three during the weekend pays a bonus once per
## weekend (solves from an earlier pass through the pool don't count). The
## puzzles themselves pay like any campaign level (stars, first solve).
## Days are the player's local days (DailyPuzzles.today()). The bonus only
## moves forward: setting the phone's date back never pays a week again.

signal changed

const KEY := "weekend"
const POOL := "shapes"
const PER_WEEKEND := 3
const SATURDAY := 5  # (day + 3) % 7: Monday 0 .. Sunday 6
const SUNDAY := 6

var _store: KeyValueStore
var _today: Callable
var _progress: Progress
var _wallet: Wallet
var _economy: EconomyRules
var _shapes: Array[BoardShape]
var _level_count: int
var _claimed := -1  # the latest week whose bonus was paid
var _week := -1  # the week `_done` belongs to
var _done := PackedInt32Array()  # levels solved during `_week`


## `today`: the player's local day number. `level_count`: puzzles in the pool.
func _init(store: KeyValueStore, today: Callable, progress: Progress, wallet: Wallet, economy: EconomyRules, shapes: Array[BoardShape], level_count: int) -> void:
	_store = store
	_today = today
	_progress = progress
	_wallet = wallet
	_economy = economy
	_shapes = shapes
	_level_count = level_count
	var saved := store.load_dict(KEY)
	_claimed = SafeRead.int_in(saved, "claimed", -1, -1, 1_000_000)
	_week = SafeRead.int_in(saved, "week", -1, -1, 1_000_000)
	for level in SafeRead.int_list(saved, "done", 0, maxi(0, level_count - 1), PER_WEEKEND):
		if not _done.has(level):
			_done.append(level)


## Monday-based week number of a day (day 0 was a Thursday).
static func week_of(day: int) -> int:
	return (day + 3) / 7


static func weekday_of(day: int) -> int:
	return (day + 3) % 7


func has_puzzles() -> bool:
	return not _shapes.is_empty() and _level_count >= PER_WEEKEND


## True on Saturdays and Sundays.
func active() -> bool:
	var weekday := weekday_of(_today.call())
	return has_puzzles() and (weekday == SATURDAY or weekday == SUNDAY)


## This weekend's three levels in the pool.
func levels() -> PackedInt32Array:
	var out := PackedInt32Array()
	if not has_puzzles():
		return out
	var sets := _level_count / PER_WEEKEND
	var first := (week_of(_today.call()) % sets) * PER_WEEKEND
	for i in PER_WEEKEND:
		out.append(first + i)
	return out


## The shape of this weekend's puzzles (the pool lists the shapes in turn).
func shape() -> BoardShape:
	if not has_puzzles():
		return null
	var sets := _level_count / PER_WEEKEND
	return _shapes[(week_of(_today.call()) % sets) % _shapes.size()]


## Records a solve of one of this weekend's levels (call it on every solve).
func note_solved(level: int) -> void:
	if not active() or not levels().has(level):
		return
	var week := week_of(_today.call())
	if week != _week:
		_week = week
		_done = PackedInt32Array()
	if not _done.has(level):
		_done.append(level)
		_save()
		changed.emit()


func _solved_this_weekend(level: int) -> bool:
	return _week == week_of(_today.call()) and _done.has(level)


func solved_count() -> int:
	var count := 0
	for level in levels():
		if _solved_this_weekend(level):
			count += 1
	return count


## The first of this weekend's levels not yet solved, or -1 when all are.
func next_level() -> int:
	for level in levels():
		if not _solved_this_weekend(level):
			return level
	return -1


## True when all three were solved this weekend and its bonus waits.
func can_claim() -> bool:
	return active() and solved_count() == PER_WEEKEND and week_of(_today.call()) > _claimed


func claimed() -> bool:
	return _claimed >= week_of(_today.call())


## Pays this weekend's bonus once: {"acorns", "lamps"}, or {} when not due.
func claim() -> Dictionary:
	if not can_claim():
		return {}
	_claimed = week_of(_today.call())
	_save()
	_wallet.earn_acorns(_economy.weekend_acorns)
	_wallet.earn_lamps(_economy.weekend_lamps)
	changed.emit()
	return {"acorns": _economy.weekend_acorns, "lamps": _economy.weekend_lamps}


func _save() -> void:
	_store.save_dict(KEY, {"claimed": _claimed, "week": _week, "done": Array(_done)})
