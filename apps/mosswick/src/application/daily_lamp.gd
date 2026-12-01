class_name DailyLamp
extends RefCounted
## One free hint lamp per calendar day of play (spec §4: "+1 daily login").
## Days are counted in UTC from the Clock port. The latest day paid is never
## lowered, so turning the phone's clock back and forth can't farm lamps: at
## most one lamp per day beyond the latest day already paid.

const KEY := "daily_lamp"
const SECONDS_PER_DAY := 86400
const MAX_DAY := 1_000_000

var _store: KeyValueStore
var _clock: Clock
var _wallet: Wallet
var _amount: int
## Acorns a day of play from the village's perk: Callable() -> int.
var extra_acorns := Callable()


func _init(store: KeyValueStore, clock: Clock, wallet: Wallet, amount := 1) -> void:
	_store = store
	_clock = clock
	_wallet = wallet
	_amount = clampi(amount, 0, 10)


## Pays today's lamp if it is due. Returns how many lamps were given.
func claim() -> int:
	var today := clampi(_clock.now_unix() / SECONDS_PER_DAY, 0, MAX_DAY)
	var last := SafeRead.int_in(_store.load_dict(KEY), "day", -1, -1, MAX_DAY)
	if last < 0:
		# First launch: the starting lamps are the welcome gift.
		_store.save_dict(KEY, {"day": today})
		return 0
	if today <= last:
		return 0
	_store.save_dict(KEY, {"day": today})
	if _amount > 0:
		_wallet.earn_lamps(_amount)
	var acorns := clampi(int(extra_acorns.call()), 0, 1000) if extra_acorns.is_valid() else 0
	if acorns > 0:
		_wallet.earn_acorns(acorns)
	return _amount
