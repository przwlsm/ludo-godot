class_name WeekGifts
extends RefCounted
## The 7-day gift calendar: one gift a day for each day the player opens the
## game, day 7 the biggest, then it starts again. It only moves on days the
## player comes back, so a missed day never takes anything away (calm,
## spec §0). Days are UTC days from the Clock port; the latest day collected
## never goes back, so turning the clock back can't collect twice.

signal changed

const KEY := "week_gifts"
const SECONDS_PER_DAY := 86400
const MAX_DAY := 1_000_000

var _store: KeyValueStore
var _clock: Clock
var _wallet: Wallet
var _economy: EconomyRules
var _step := 0  # the calendar day collected next, 0..6
var _last := -1  # the UTC day of the last collection


func _init(store: KeyValueStore, clock: Clock, wallet: Wallet, economy: EconomyRules) -> void:
	_store = store
	_clock = clock
	_wallet = wallet
	_economy = economy
	var saved := store.load_dict(KEY)
	_step = SafeRead.int_in(saved, "step", 0, 0, days() - 1)
	_last = SafeRead.int_in(saved, "last", -1, -1, MAX_DAY)


## Days in the calendar.
func days() -> int:
	return _economy.week_gifts.size()


## The gift of each calendar day: [{"kind", "amount"}].
func gifts() -> Array:
	var out := []
	for entry: Array in _economy.week_gifts:
		out.append({"kind": entry[0], "amount": int(entry[1])})
	return out


## The calendar day (0..6) whose gift is next.
func step() -> int:
	return _step


## True when today's gift is waiting.
func ready() -> bool:
	return days() > 0 and _today() > _last


## Collects today's gift: pays it and returns {"day": 1..7, "kind",
## "amount"}, or {} when there is none today.
func claim() -> Dictionary:
	if not ready():
		return {}
	var gift: Dictionary = gifts()[_step]
	gift["day"] = _step + 1
	_last = _today()
	_step = (_step + 1) % days()
	_store.save_dict(KEY, {"step": _step, "last": _last})
	match gift.kind:
		"acorns":
			_wallet.earn_acorns(gift.amount)
		"lamps":
			_wallet.earn_lamps(gift.amount)
	changed.emit()
	return gift


func _today() -> int:
	return clampi(_clock.now_unix() / SECONDS_PER_DAY, 0, MAX_DAY)
