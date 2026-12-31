class_name PlayLog
extends RefCounted
## How long each toy was played with, so the favourites can lie on top. Old play
## counts less and less: the case follows what the player likes now. Stays on the
## phone; anything odd in the saved file counts as never played.

const KEY := "played"
const HALF_LIFE := 14.0 * 86400.0  # s until play counts half
const GLANCE := 15.0  # s: less than this was only a look, and moves nothing
const LONGEST := 4.0 * 3600.0  # s one sitting may add
const MOST := 1.0e7

var _store: KeyValueStore
var _clock: Clock
var _toys: Array[String]  # in the order of the case
var _played := {}  # toy -> seconds, as they counted at `_at`
var _at := 0


func _init(store: KeyValueStore, clock: Clock, toys: Array[String]) -> void:
	_store = store
	_clock = clock
	_toys = toys
	var data := store.load_dict(KEY)
	var saved: Variant = data.get("seconds")
	var seconds: Dictionary = saved if saved is Dictionary else {}
	for toy in toys:
		_played[toy] = SafeRead.float_in(seconds, toy, 0.0, 0.0, MOST)
	_at = int(SafeRead.float_in(data, "at", clock.now_unix(), 0.0, 1.0e11))
	_age()


func add(toy: String, seconds: float) -> void:
	if not _played.has(toy) or not is_finite(seconds) or seconds <= 0.0:
		return
	_age()
	_played[toy] = minf(_played[toy] + minf(seconds, LONGEST), MOST)
	_store.save_dict(KEY, {"seconds": _played, "at": _at})


func seconds_of(toy: String) -> float:
	return _played.get(toy, 0.0)


## The most played first; those never really played keep the order of the case.
func order() -> Array[String]:
	var loved: Array[String] = _toys.filter(func(toy: String) -> bool: return _played[toy] >= GLANCE)
	loved.sort_custom(func(one: String, other: String) -> bool:
		if _played[one] == _played[other]:
			return _toys.find(one) < _toys.find(other)
		return _played[one] > _played[other])
	return loved + _toys.filter(func(toy: String) -> bool: return not loved.has(toy))


## A clock set back must not make old play grow.
func _age() -> void:
	var now := _clock.now_unix()
	var fades := pow(0.5, maxf(0.0, now - _at) / HALF_LIFE)
	for toy: String in _played:
		_played[toy] *= fades
	_at = now
