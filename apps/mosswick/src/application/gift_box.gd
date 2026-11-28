class_name GiftBox
extends RefCounted
## The mystery gift: every few new solves (a first campaign solve or today's
## daily), a gift opens and pays acorns or lamps, drawn from the economy's
## table through the RandomProvider port. Replays never count, so it can't
## be farmed. Saved on the device; the count is range-checked on load.

signal changed

const KEY := "gift_box"

var _store: KeyValueStore
var _wallet: Wallet
var _random: RandomProvider
var _economy: EconomyRules
var _count := 0


func _init(store: KeyValueStore, wallet: Wallet, random: RandomProvider, economy: EconomyRules) -> void:
	_store = store
	_wallet = wallet
	_random = random
	_economy = economy
	_count = SafeRead.int_in(store.load_dict(KEY), "count", 0, 0, every() - 1)


## Solves needed to open a gift.
func every() -> int:
	return _economy.gift_every


## New solves counted towards the next gift (0 .. every - 1).
func count() -> int:
	return _count


## Counts a new solve. On every `every`th it opens a gift, pays it and
## returns {"kind": "acorns" | "lamps", "amount": int}; otherwise {}.
func count_solve() -> Dictionary:
	_count += 1
	var gift := {}
	if _count >= every():
		_count = 0
		gift = _draw()
		pay(gift)
	_store.save_dict(KEY, {"count": _count})
	changed.emit()
	return gift


## Pays a gift (also used when an ad doubles one).
func pay(gift: Dictionary) -> void:
	var amount: int = gift.get("amount", 0)
	match gift.get("kind", ""):
		"acorns":
			_wallet.earn_acorns(amount)
		"lamps":
			_wallet.earn_lamps(amount)


## Counts a first-time solve into `box` (when there is one) and notes on the
## report what opened and how far the next gift is. Replays don't count.
static func count_into(box: GiftBox, report: SolveReport) -> void:
	if box == null or not report.first_time:
		return
	report.gift = box.count_solve()
	report.gift_count = box.count()
	report.gift_every = box.every()


func _draw() -> Dictionary:
	var total := 0
	for entry: Array in _economy.gift_table:
		total += int(entry[0])
	if total <= 0:
		return {}
	var roll := _random.next_int(1, total)
	for entry: Array in _economy.gift_table:
		roll -= int(entry[0])
		if roll <= 0:
			return {"kind": entry[1], "amount": int(entry[2])}
	return {}
