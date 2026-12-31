class_name DailyPuzzles
extends RefCounted
## The daily puzzle (spec §6): one per local calendar day from the daily pool,
## the same for everyone on that date. Solving today's pays acorns plus a
## streak bonus, and monthly milestones pay once each. A streak freeze, bought
## with acorns, covers one missed day. Only today's puzzle pays, and only once,
## so the calendar can't be farmed. The latest day paid only moves forward, so
## setting the phone's date back never pays a day again.

signal changed

const KEY := "daily"
const SECONDS_PER_DAY := 86400
const MAX_DAY := 1_000_000
const MAX_FREEZES := 2
## Days of history kept in the save (enough for the calendar and the streak).
const KEEP_DAYS := 400

var pool: String
## Counts today's solve towards the mystery gift (optional).
var gift_box: GiftBox
var _store: KeyValueStore
var _clock: Clock
var _wallet: Wallet
var _economy: EconomyRules
var _bank: PuzzleBank
var _offset_seconds: int
var _solved := {}  # day -> true
var _frozen := {}  # day -> true (missed, covered by a freeze)
var _claimed := {}  # "month:days" -> true
var _freezes := 0
var _freeze_week := -1  # the last week a free freeze was given
var _last_paid := -1  # the latest day whose solve was paid (never lowered)
## The restored village's perks (set by the composition root), or null.
var perks: VillagePerks


func _init(store: KeyValueStore, clock: Clock, wallet: Wallet, economy: EconomyRules, bank: PuzzleBank, p_pool := "daily", utc_offset_minutes := 0) -> void:
	_store = store
	_clock = clock
	_wallet = wallet
	_economy = economy
	_bank = bank
	pool = p_pool
	_offset_seconds = clampi(utc_offset_minutes, -14 * 60, 14 * 60) * 60
	var saved := store.load_dict(KEY)
	for day in SafeRead.int_list(saved, "solved", 0, MAX_DAY, KEEP_DAYS):
		_solved[day] = true
	for day in SafeRead.int_list(saved, "frozen", 0, MAX_DAY, KEEP_DAYS):
		_frozen[day] = true
	_freezes = SafeRead.int_in(saved, "freezes", 0, 0, MAX_FREEZES)
	_freeze_week = SafeRead.int_in(saved, "freeze_week", -1, -1, 1_000_000)
	_last_paid = SafeRead.int_in(saved, "last_paid", -1, -1, MAX_DAY)
	for day: int in _solved:
		_last_paid = maxi(_last_paid, day)  # saves from before last_paid existed
	var claimed: Variant = saved.get("claimed")
	if claimed is Array:
		for entry: Variant in claimed.slice(0, 200):
			if entry is String and entry.length() <= 16:
				_claimed[entry] = true


## Today's number: whole local days since 1970-01-01.
func today() -> int:
	return clampi(floori(float(_clock.now_unix() + _offset_seconds) / SECONDS_PER_DAY), 0, MAX_DAY)


## {year, month, day, weekday} of a day number (weekday 0 = Sunday).
static func date_of(day: int) -> Dictionary:
	return Time.get_date_dict_from_unix_time(day * SECONDS_PER_DAY)


## The day number of a calendar date.
static func day_of(year: int, month: int, day: int) -> int:
	return floori(float(Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": day, "hour": 0, "minute": 0, "second": 0})) / SECONDS_PER_DAY)


func has_puzzles() -> bool:
	return _bank.level_count(pool) > 0


func puzzle_for(day: int) -> Puzzle:
	var count := _bank.level_count(pool)
	return _bank.puzzle(pool, posmod(day, count)) if count > 0 else null


func is_solved(day: int) -> bool:
	return _solved.has(day)


func is_frozen(day: int) -> bool:
	return _frozen.has(day)


func freezes() -> int:
	return _freezes


## Days in a row, ending today (if solved) or yesterday, frozen days included.
func streak() -> int:
	var day := today()
	if not _solved.has(day):
		day -= 1
	var count := 0
	while day >= 0 and (_solved.has(day) or _frozen.has(day)) and count < KEEP_DAYS:
		count += 1
		day -= 1
	return count


## Days solved in the month of `day`.
func solved_in_month(day: int) -> int:
	var date := date_of(day)
	var first := day_of(date.year, date.month, 1)
	var count := 0
	for d in range(first, first + 31):
		var other := date_of(d)
		if other.month != date.month:
			break
		if _solved.has(d):
			count += 1
	return count


## Spends freezes on missed days right before today, if they cover the whole gap.
## Call when the app starts or the calendar opens.
func refresh() -> void:
	var last := -1
	for day: int in _solved:
		last = maxi(last, day)
	for day: int in _frozen:
		last = maxi(last, day)
	var yesterday := today() - 1
	if last < 0 or last >= yesterday:
		return
	var missed := yesterday - last
	if missed > _freezes:
		return
	for day in range(last + 1, yesterday + 1):
		_frozen[day] = true
	_freezes -= missed
	_save()


func can_buy_freeze() -> bool:
	return _freezes < MAX_FREEZES and _wallet.acorns >= _economy.streak_freeze_cost


func buy_freeze() -> bool:
	if _freezes >= MAX_FREEZES or not _wallet.spend_acorns(_economy.streak_freeze_cost):
		return false
	_freezes += 1
	_save()
	return true


## The village's weekly freeze: one free streak freeze per week (Monday to
## Sunday), while there is room for it. The latest week given is never
## lowered, so moving the clock back can't give more. True when one was given.
func grant_weekly_freeze() -> bool:
	if perks == null or not perks.has("weekly_freeze"):
		return false
	var week := (today() + 3) / 7  # day 0 was a Thursday: weeks start on Mondays
	if week <= _freeze_week or _freezes >= MAX_FREEZES:
		return false
	_freeze_week = week
	_freezes = mini(MAX_FREEZES, _freezes + perks.amount("weekly_freeze"))
	_save()
	return true


## Records today's solve and pays it. Any other day, or a replay, pays nothing.
func complete(day: int, perfect: bool) -> SolveReport:
	if day != today() or day <= _last_paid or _solved.has(day) or puzzle_for(day) == null:
		return SolveReport.new(0, 0, false)
	_solved[day] = true
	_last_paid = day
	var pay := _economy.daily_pay(streak())
	if perfect:
		pay += roundi(_economy.daily_reward * _economy.perfect_bonus)
	var bonus := 0
	var date := date_of(day)
	var count := solved_in_month(day)
	for milestone: Array in _economy.daily_milestones:
		var key := "%d-%d:%d" % [date.year, date.month, milestone[0]]
		if count >= milestone[0] and not _claimed.has(key):
			_claimed[key] = true
			bonus += milestone[1]
	var doubled := pay if perks != null and perks.has("daily_double") else 0
	_wallet.earn_acorns(pay + bonus + doubled)
	_save()
	var report := SolveReport.new(pay, bonus, true)
	report.bonus_name = "Monthly milestone"
	report.perk_bonus = doubled
	report.perk_name = "Mill sacks" if doubled > 0 else ""
	# Every streak_lamp_every days in a row: a hint lamp. Only today's first
	# solve gets here, so each milestone pays once.
	report.streak_days = streak()
	var every := _economy.streak_lamp_every
	if every > 0 and _economy.streak_lamps > 0 and report.streak_days > 0 and report.streak_days % every == 0:
		report.streak_lamps = _economy.streak_lamps
		_wallet.earn_lamps(report.streak_lamps)
	GiftBox.count_into(gift_box, report)
	return report


## The milestone for `days` in the month of `day`: true once paid.
func milestone_claimed(day: int, days: int) -> bool:
	var date := date_of(day)
	return _claimed.has("%d-%d:%d" % [date.year, date.month, days])


func _save() -> void:
	# Trim by the newest day kept, not the phone's clock: moving the date
	# forward must never drop days that were already paid.
	var floor_day := maxi(_last_paid, today()) - KEEP_DAYS
	var solved := _solved.keys().filter(func(d: int) -> bool: return d > floor_day)
	var frozen := _frozen.keys().filter(func(d: int) -> bool: return d > floor_day)
	solved.sort()
	frozen.sort()
	_store.save_dict(KEY, {"solved": solved, "frozen": frozen, "freezes": _freezes, "freeze_week": _freeze_week, "last_paid": _last_paid, "claimed": _claimed.keys().slice(-200)})
	changed.emit()
