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
var lamps_per_day := 1
var lamps_per_ad := 1
var ad_lamps_per_day := 10
## Daily puzzle (spec §6, §7): base pay, +step per streak day up to cap.
var daily_reward := 30
var daily_streak_step := 5
var daily_streak_cap := 50
var streak_freeze_cost := 200
## Monthly milestones: [days solved this month, acorns], ascending.
var daily_milestones: Array = [[7, 50], [14, 100], [21, 150], [28, 250]]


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
	var milestones := _milestones(data.get("daily_milestones"))
	if not milestones.is_empty():
		rules.daily_milestones = milestones
	return rules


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


## Acorns for solving a puzzle of `band`; a perfect solve adds the bonus.
func solve_reward(band: int, perfect: bool) -> int:
	var base := solve_by_band[clampi(band, 1, 4)]
	return base + (roundi(base * perfect_bonus) if perfect else 0)
