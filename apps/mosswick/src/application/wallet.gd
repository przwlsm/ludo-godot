class_name Wallet
extends RefCounted
## Acorns (the only currency, spec §7) and hint lamps, saved on the device.
## Amounts are always whole, never negative and capped, whatever the save holds.

signal changed

const KEY := "wallet"
const MAX_AMOUNT := 1_000_000_000

var acorns: int:
	get:
		return _acorns
var lamps: int:
	get:
		return _lamps

var _store: KeyValueStore
var _acorns := 0
var _lamps := 0


func _init(store: KeyValueStore, start_lamps: int) -> void:
	_store = store
	var saved := store.load_dict(KEY)
	_acorns = SafeRead.int_in(saved, "acorns", 0, 0, MAX_AMOUNT)
	_lamps = SafeRead.int_in(saved, "lamps", start_lamps, 0, MAX_AMOUNT)


func earn_acorns(amount: int) -> void:
	if amount > 0:
		_acorns = mini(_acorns + amount, MAX_AMOUNT)
		_save()


## Takes acorns if there are enough. Returns false and changes nothing otherwise.
func spend_acorns(amount: int) -> bool:
	if amount < 0 or amount > _acorns:
		return false
	_acorns -= amount
	_save()
	return true


func earn_lamps(amount: int) -> void:
	if amount > 0:
		_lamps = mini(_lamps + amount, MAX_AMOUNT)
		_save()


func spend_lamp() -> bool:
	if _lamps <= 0:
		return false
	_lamps -= 1
	_save()
	return true


func _save() -> void:
	_store.save_dict(KEY, {"acorns": _acorns, "lamps": _lamps})
	changed.emit()
