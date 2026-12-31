class_name AdRewards
extends RefCounted
## What watching a rewarded ad pays, with daily caps so ads can't flood the
## economy: a hint lamp (up to `ad_lamps_per_day`), or doubling a new
## solve's acorns or a mystery gift (up to `ad_doubles_per_day` together).
## A reward is paid only when the ad port says it was watched to the end,
## and each solve or gift can be doubled once. Counts reset each UTC day.

signal changed

const KEY := "ad_rewards"
const SECONDS_PER_DAY := 86400
const MAX_DAY := 1_000_000

var _ads: RewardedAds
var _wallet: Wallet
var _store: KeyValueStore
var _clock: Clock
var _economy: EconomyRules
var _gifts: GiftBox
var _state := {"day": -1, "lamps": 0, "doubles": 0}


func _init(ads: RewardedAds, wallet: Wallet, store: KeyValueStore, clock: Clock, economy: EconomyRules, gifts: GiftBox) -> void:
	_ads = ads
	_wallet = wallet
	_store = store
	_clock = clock
	_economy = economy
	_gifts = gifts
	var saved := store.load_dict(KEY)
	_state = {
		"day": SafeRead.int_in(saved, "day", -1, -1, MAX_DAY),
		"lamps": SafeRead.int_in(saved, "lamps", 0, 0, 1000),
		"doubles": SafeRead.int_in(saved, "doubles", 0, 0, 1000),
	}


## True when an ad for a lamp can be offered now.
func can_give_lamp() -> bool:
	_roll_day()
	return _economy.lamps_per_ad > 0 and _state.lamps < _economy.ad_lamps_per_day and _ads.available()


## True when this solve's acorns may be doubled by an ad.
func can_double(report: SolveReport) -> bool:
	_roll_day()
	return report != null and report.first_time and not report.doubled and report.total() > 0 \
		and _state.doubles < _economy.ad_doubles_per_day and _ads.available()


## True when this gift may be doubled by an ad.
func can_double_gift(gift: Dictionary) -> bool:
	_roll_day()
	return not gift.is_empty() and not gift.get("doubled", false) and int(gift.get("amount", 0)) > 0 \
		and _state.doubles < _economy.ad_doubles_per_day and _ads.available()


## Shows an ad; when watched, pays a lamp. Returns the lamps given.
func watch_for_lamp() -> int:
	if not can_give_lamp():
		return 0
	if not await _ads.show_ad("lamp"):
		return 0
	_state.lamps += 1
	_save()
	_wallet.earn_lamps(_economy.lamps_per_ad)
	return _economy.lamps_per_ad


## Shows an ad; when watched, pays the solve's acorns again. Returns the
## extra acorns.
func watch_to_double(report: SolveReport) -> int:
	if not can_double(report):
		return 0
	report.doubled = true  # before the await: a second tap can't start another
	if not await _ads.show_ad("double_acorns"):
		report.doubled = false
		return 0
	_state.doubles += 1
	_save()
	var extra := report.total()
	_wallet.earn_acorns(extra)
	return extra


## Shows an ad; when watched, pays the gift again. Returns the extra amount.
func watch_to_double_gift(gift: Dictionary) -> int:
	if not can_double_gift(gift):
		return 0
	gift["doubled"] = true
	if not await _ads.show_ad("double_gift"):
		gift["doubled"] = false
		return 0
	_state.doubles += 1
	_save()
	_gifts.pay(gift)
	return int(gift.amount)


func _roll_day() -> void:
	var today := clampi(_clock.now_unix() / SECONDS_PER_DAY, 0, MAX_DAY)
	# Only a later day resets the caps: setting the date back keeps them used.
	if today > _state.day:
		_state = {"day": today, "lamps": 0, "doubles": 0}


func _save() -> void:
	_store.save_dict(KEY, _state)
	changed.emit()
