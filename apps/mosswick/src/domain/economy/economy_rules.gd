class_name EconomyRules
extends RefCounted
## Every tunable number of the economy (spec §7), read from data/economy.json
## by the composition root. Missing or out-of-range values fall back to the
## spec's numbers, so a broken file can never hand out millions of acorns.

const MAX_REWARD := 10_000

## Acorns for a solve, by band (index 1 Easy .. 4 Expert).
var solve_by_band: PackedInt32Array = [0, 10, 15, 25, 40]
## Extra share for a perfect solve: 0.5 = +50%.
var perfect_bonus := 0.5
var chapter_complete := 100
var start_lamps := 5
var lamps_per_day := 0
var lamps_per_ad := 1
var ad_lamps_per_day := 5
## Daily puzzle (spec §6, §7): base pay, +step per streak day up to cap.
var daily_reward := 30
var daily_streak_step := 5
var daily_streak_cap := 50
var streak_freeze_cost := 200
## Monthly milestones: [days solved this month, acorns], ascending.
var daily_milestones: Array = [[7, 50], [14, 100], [21, 150], [28, 250]]
## Stars: the target time is this many seconds per cell, by band (index 1..4),
## times `par_two_each` on boards with two pieces per line.
var par_per_cell: PackedFloat32Array = [0.0, 2.6, 3.4, 4.4, 5.6]
var par_two_each := 1.4
## Acorns for each star first earned on a replay (the first solve pays as usual).
var star_bonus := 5
## A one-time gift for finishing the tutorial, so the first building is near.
var tutorial_gift := 40
## The mystery gift: one opens every `gift_every` new solves. Each entry of
## `gift_table` is [weight, "acorns" | "lamps", amount].
var gift_every := 5
var gift_table: Array = [[50, "acorns", 30], [25, "acorns", 60], [20, "acorns", 80], [5, "acorns", 150]]
## Rewarded ads a player may watch per day to double a solve's acorns or a gift.
var ad_doubles_per_day := 10
## Weekend Garden: the bonus for solving all three of a weekend's puzzles.
var weekend_acorns := 100
var weekend_lamps := 2
## Lamps for finishing every level of an area (Village, Observatory Hill...).
var area_lamps := 2
## Lamps each time the daily streak reaches a multiple of this many days.
var streak_lamp_every := 15
var streak_lamps := 1
## Acorns for finishing a whole journey (every level of every area).
var journey_acorns := 500
## The 7-day gift calendar: one [kind, amount] per day, the last the biggest.
var week_gifts: Array = [["acorns", 20], ["acorns", 40], ["acorns", 30], ["acorns", 40], ["acorns", 50], ["acorns", 80], ["acorns", 120]]


static func from_dict(data: Dictionary) -> EconomyRules:
	var rules := EconomyRules.new()
	var bands: Dictionary = data.get("solve_by_band", {}) if data.get("solve_by_band") is Dictionary else {}
	var names := ["", "easy", "medium", "hard", "expert"]
	for band in range(1, 5):
		rules.solve_by_band[band] = SafeRead.int_in(bands, names[band], rules.solve_by_band[band], 0, MAX_REWARD)
	rules.perfect_bonus = SafeRead.float_in(data, "perfect_bonus", rules.perfect_bonus, 0.0, 3.0)
	rules.chapter_complete = SafeRead.int_in(data, "chapter_complete", rules.chapter_complete, 0, MAX_REWARD)
	rules.start_lamps = SafeRead.int_in(data, "start_lamps", rules.start_lamps, 0, 100)
	rules.lamps_per_day = SafeRead.int_in(data, "lamps_per_day", rules.lamps_per_day, 0, 10)
	rules.lamps_per_ad = SafeRead.int_in(data, "lamps_per_ad", rules.lamps_per_ad, 0, 10)
	rules.ad_lamps_per_day = SafeRead.int_in(data, "ad_lamps_per_day", rules.ad_lamps_per_day, 0, 100)
	rules.daily_reward = SafeRead.int_in(data, "daily_reward", rules.daily_reward, 0, MAX_REWARD)
	rules.daily_streak_step = SafeRead.int_in(data, "daily_streak_step", rules.daily_streak_step, 0, 1000)
	rules.daily_streak_cap = SafeRead.int_in(data, "daily_streak_cap", rules.daily_streak_cap, 0, MAX_REWARD)
	rules.streak_freeze_cost = SafeRead.int_in(data, "streak_freeze_cost", rules.streak_freeze_cost, 1, MAX_REWARD)
	var pars: Dictionary = data.get("par_seconds_per_cell", {}) if data.get("par_seconds_per_cell") is Dictionary else {}
	for band in range(1, 5):
		rules.par_per_cell[band] = SafeRead.float_in(pars, names[band], rules.par_per_cell[band], 0.5, 60.0)
	rules.par_two_each = SafeRead.float_in(data, "par_two_each", rules.par_two_each, 1.0, 4.0)
	rules.star_bonus = SafeRead.int_in(data, "star_bonus", rules.star_bonus, 0, 1000)
	rules.tutorial_gift = SafeRead.int_in(data, "tutorial_gift", rules.tutorial_gift, 0, 1000)
	rules.gift_every = SafeRead.int_in(data, "gift_every", rules.gift_every, 2, 50)
	rules.ad_doubles_per_day = SafeRead.int_in(data, "ad_doubles_per_day", rules.ad_doubles_per_day, 0, 100)
	var table := _gift_table(data.get("gift_table"))
	if not table.is_empty():
		rules.gift_table = table
	rules.weekend_acorns = SafeRead.int_in(data, "weekend_acorns", rules.weekend_acorns, 0, 1000)
	rules.weekend_lamps = SafeRead.int_in(data, "weekend_lamps", rules.weekend_lamps, 0, 20)
	rules.area_lamps = SafeRead.int_in(data, "area_lamps", rules.area_lamps, 0, 20)
	rules.streak_lamp_every = SafeRead.int_in(data, "streak_lamp_every", rules.streak_lamp_every, 0, 365)
	rules.streak_lamps = SafeRead.int_in(data, "streak_lamps", rules.streak_lamps, 0, 10)
	rules.journey_acorns = SafeRead.int_in(data, "journey_acorns", rules.journey_acorns, 0, 100_000)
	var week := _week_gifts(data.get("week_gifts"))
	if week.size() == 7:
		rules.week_gifts = week
	var milestones := _milestones(data.get("daily_milestones"))
	if not milestones.is_empty():
		rules.daily_milestones = milestones
	return rules


## About how many solves of this band (index 1..4) earn `acorns`.
func puzzles_for(acorns: int, band: int) -> int:
	var each := solve_by_band[clampi(band, 1, 4)]
	if acorns <= 0 or each <= 0:
		return 0
	return ceili(float(acorns) / each)


## Up to 8 [weight 1-1000, "acorns" 1-500 | "lamps" 1-10] entries; anything
## else is dropped.
static func _gift_table(value: Variant) -> Array:
	var out := []
	if not value is Array:
		return out
	for entry: Variant in value:
		if out.size() >= 8:
			break
		if not entry is Array or entry.size() != 3 or not (entry[0] is int or entry[0] is float) or not entry[1] is String or not (entry[2] is int or entry[2] is float):
			continue
		var weight := int(entry[0])
		var amount := int(entry[2])
		var top := 500 if entry[1] == "acorns" else 10 if entry[1] == "lamps" else 0
		if weight >= 1 and weight <= 1000 and amount >= 1 and amount <= top:
			out.append([weight, entry[1], amount])
	return out


## Exactly the entries that are ["acorns" 1-1000 | "lamps" 1-20, amount].
static func _week_gifts(value: Variant) -> Array:
	var out := []
	if not value is Array:
		return out
	for entry: Variant in value:
		if out.size() >= 7 or not entry is Array or entry.size() != 2 or not entry[0] is String or not (entry[1] is int or entry[1] is float):
			return []
		var top := 1000 if entry[0] == "acorns" else 20 if entry[0] == "lamps" else 0
		var amount := int(entry[1])
		if amount < 1 or amount > top:
			return []
		out.append([entry[0], amount])
	return out


## Acorns for today's daily puzzle when the streak (counting today) is `streak` days.
func daily_pay(streak: int) -> int:
	return daily_reward + mini(maxi(0, streak - 1) * daily_streak_step, daily_streak_cap)


## Up to 6 [day 1-31, acorns] pairs with rising days; anything else is dropped.
static func _milestones(value: Variant) -> Array:
	var out := []
	if not value is Array:
		return out
	var last_day := 0
	for entry: Variant in value:
		if out.size() >= 6:
			break
		if not entry is Array or entry.size() != 2 or not (entry[0] is int or entry[0] is float) or not (entry[1] is int or entry[1] is float):
			continue
		var day := int(entry[0])
		var acorns := int(entry[1])
		if day > last_day and day <= 31 and acorns >= 0 and acorns <= MAX_REWARD:
			out.append([day, acorns])
			last_day = day
	return out


## The target time (whole seconds) for a puzzle, for its time star.
func par_seconds(size: int, band: int, k: int) -> int:
	var seconds := clampi(size, 1, 30) ** 2 * par_per_cell[clampi(band, 1, 4)] * (par_two_each if k > 1 else 1.0)
	return maxi(10, roundi(seconds / 5.0) * 5)


## Stars for a solve: one for solving, one for no hints or slips, one for
## beating the target time (`seconds` <= 0 means the time wasn't kept).
func stars_for(perfect: bool, seconds: int, par: int) -> int:
	return 1 + (1 if perfect else 0) + (1 if seconds > 0 and seconds <= par else 0)


## Acorns for solving a puzzle of `band`; a perfect solve adds the bonus.
func solve_reward(band: int, perfect: bool) -> int:
	var base := solve_by_band[clampi(band, 1, 4)]
	return base + (roundi(base * perfect_bonus) if perfect else 0)
