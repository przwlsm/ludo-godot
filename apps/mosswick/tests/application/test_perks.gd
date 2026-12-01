extends MossTestSuite
## The restored village's rewards: each building's one-time gift (paid once,
## also for buildings restored before gifts existed), the gift for restoring
## them all, and the perks that last (daily acorns, acorn share, weekly
## freeze, double daily, star acorns, perfect acorns). No perk gives lamps:
## lamps come only from ads, purchases, finishing an area and weekends.

const DAY := 20_000


class FakeBank:
	extends PuzzleBank

	var puzzles: Array = []

	func level_count(_pool: String) -> int:
		return puzzles.size()

	func puzzle(_pool: String, level: int) -> Puzzle:
		return puzzles[level] if level >= 0 and level < puzzles.size() else null


func _buildings() -> Array[Building]:
	return Building.list_from({"buildings": [
		{"id": "cottage", "name": "Cottage", "gift": {"acorns": 60}, "perk": {"id": "daily_acorns", "amount": 20, "title": "Tea", "text": "+20 acorns a day"}},
		{"id": "well", "name": "Well", "gift": {"acorns": 100}, "perk": {"id": "acorn_bonus", "amount": 10}},
		{"id": "bakery", "name": "Bakery", "perk": {"id": "weekly_freeze", "amount": 1}},
		{"id": "mill", "name": "Mill", "perk": {"id": "daily_double", "amount": 1}},
		{"id": "tower", "name": "Tower", "perk": {"id": "star_bonus", "amount": 1}},
		{"id": "workshop", "name": "Workshop", "perk": {"id": "perfect_bonus", "amount": 10}},
	]})


var _solved := {}  # building index -> puzzles solved in its chapter


func _village(store: KeyValueStore, wallet: Wallet) -> Restoration:
	_solved = {}
	var village := Restoration.new(store, wallet, _buildings(), {"acorns": 300, "title": "Village Keeper"})
	village.solved_in = _solved_in
	return village


func _solved_in(index: int) -> int:
	return _solved.get(index, 0)


## Finishes these buildings' chapters (in order), which restores them.
func _restore(village: Restoration, ids: Array) -> void:
	for id: String in ids:
		_solved[village.index_of(id)] = Restoration.PUZZLES_EACH
	village.sync()
	for id: String in ids:
		expect_true(village.is_restored(id), "restored %s" % id)


func test_perk_data_is_checked() -> void:
	var odd := Building.from_dict({"id": "x", "name": "X", "cost": 1, "gift": {"lamps": 99999, "acorns": -4}, "perk": {"id": "free_everything", "amount": 5}})
	expect_eq(odd.gift_lamps, Building.MAX_GIFT, "gifts are capped")
	expect_eq(odd.gift_acorns, 0)
	expect_eq(odd.perk, "", "an unknown perk does nothing")
	expect_eq(Building.from_dict({"id": "y", "name": "Y", "perk": {"id": "daily_acorns", "amount": 0}}).perk, "", "a perk of nothing is no perk")
	expect_eq(Building.from_dict({"id": "z", "name": "Z", "perk": {"id": "free_first_hint", "amount": 1}}).perk, "", "no perk gives free hints")


func test_a_restore_gift_is_paid_once() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var village := _village(store, wallet)
	_restore(village, ["cottage"])
	expect_eq(wallet.acorns, 60, "the cottage's gift")
	expect_eq(wallet.lamps, 0, "never lamps")
	expect_eq(village.pay_gifts(), {"lamps": 0, "acorns": 0}, "never twice")
	var again := _village(store, wallet)
	expect_eq(again.pay_gifts(), {"lamps": 0, "acorns": 0}, "not after a restart either")
	expect_eq(wallet.acorns, 60)


func test_buildings_restored_before_gifts_get_them() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	store.save_dict(Restoration.KEY, {"restored": ["cottage", "well"]})
	var village := _village(store, wallet)
	expect_eq(village.pay_gifts(), {"lamps": 0, "acorns": 160})
	expect_eq(village.pay_gifts(), {"lamps": 0, "acorns": 0})


func test_the_whole_village_pays_its_gift_and_title_once() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	wallet.earn_acorns(60)
	var village := _village(store, wallet)
	var perks := VillagePerks.new(village, store)
	_restore(village, ["cottage", "well", "bakery", "mill", "tower"])
	expect_eq(perks.title(), "", "not yet")
	var before := wallet.acorns
	_restore(village, ["workshop"])
	expect_true(village.is_complete())
	expect_eq(wallet.acorns, before + 300, "the gift for all six")
	expect_eq(wallet.lamps, 0)
	expect_eq(perks.title(), "Village Keeper")
	expect_eq(village.pay_gifts(), {"lamps": 0, "acorns": 0})


func test_perks_come_only_from_restored_buildings() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	wallet.earn_acorns(20)
	var village := _village(store, wallet)
	var perks := VillagePerks.new(village, store)
	expect_false(perks.has("daily_acorns"))
	_restore(village, ["cottage", "well"])
	expect_eq(perks.amount("daily_acorns"), 20)
	expect_eq(perks.amount("acorn_bonus"), 10)
	expect_false(perks.has("perfect_bonus"))
	expect_eq(perks.earned().size(), 2)


func test_grandmas_tea_pays_acorns_each_day() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var village := _village(store, wallet)
	_restore(village, ["cottage"])
	var acorns_before := wallet.acorns
	var clock := FixedClock.new(DAY * 86400)
	var day := DailyLamp.new(store, clock, wallet, 0)
	var perks := VillagePerks.new(village, store)  # kept: a Callable doesn't keep it alive
	day.extra_acorns = perks.amount.bind("daily_acorns")
	day.claim()  # first launch: the start
	clock.unix += 86400
	expect_eq(day.claim(), 0, "no free lamp")
	expect_eq(wallet.acorns, acorns_before + 20, "Grandma's tea")
	expect_eq(day.claim(), 0)
	expect_eq(wallet.acorns, acorns_before + 20, "once a day")
	expect_eq(wallet.lamps, 0)


func test_the_wishing_well_and_star_gazing_add_acorns() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	wallet.earn_acorns(50)
	var village := _village(store, wallet)
	_restore(village, ["cottage", "well", "bakery", "mill", "tower"])
	var bank := FakeBank.new()
	bank.puzzles = [small_puzzle()]
	var campaign := Campaign.new("village", bank, Progress.new(store), wallet, EconomyRules.new())
	var plain := Campaign.new("village", bank, Progress.new(MemoryStore.new()), Wallet.new(MemoryStore.new(), 0), EconomyRules.new())
	campaign.perks = VillagePerks.new(village, store)
	var report := campaign.complete(0, true, 1)
	var base := plain.complete(0, true, 1)
	var share := maxi(1, roundi((base.acorns + base.chapter_bonus) * 10 / 100.0))
	expect_eq(report.perk_bonus, share + report.stars, "10% more, and 1 acorn a star")
	expect_eq(report.total(), base.total() + report.perk_bonus)


func test_honey_tarts_give_one_freeze_a_week() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	wallet.earn_acorns(30)
	var village := _village(store, wallet)
	_restore(village, ["cottage", "well", "bakery"])
	var clock := FixedClock.new(DAY * 86400)
	var bank := FakeBank.new()
	bank.puzzles = [small_puzzle()]
	var daily := DailyPuzzles.new(store, clock, wallet, EconomyRules.new(), bank)
	daily.perks = VillagePerks.new(village, store)
	expect_true(daily.grant_weekly_freeze())
	expect_false(daily.grant_weekly_freeze(), "once a week")
	expect_eq(daily.freezes(), 1)
	clock.unix += 7 * 86400
	expect_true(daily.grant_weekly_freeze(), "a new week, a new freeze")
	clock.unix -= 14 * 86400
	expect_false(daily.grant_weekly_freeze(), "turning the clock back gives nothing")


func test_mill_sacks_double_the_daily() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	wallet.earn_acorns(40)
	var village := _village(store, wallet)
	_restore(village, ["cottage", "well", "bakery", "mill"])
	var bank := FakeBank.new()
	bank.puzzles = [small_puzzle()]
	var daily := DailyPuzzles.new(store, FixedClock.new(DAY * 86400), wallet, EconomyRules.new(), bank)
	daily.perks = VillagePerks.new(village, store)
	var report := daily.complete(daily.today(), false)
	expect_eq(report.perk_bonus, report.acorns, "the pay again")
	expect_eq(report.perk_name, "Mill sacks")


func test_lantern_light_pays_for_perfect_first_solves() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var village := _village(store, wallet)
	_restore(village, ["cottage", "well", "bakery", "mill", "tower", "workshop"])
	var bank := FakeBank.new()
	bank.puzzles = [small_puzzle(), small_puzzle()]
	var campaign := Campaign.new("village", bank, Progress.new(store), wallet, EconomyRules.new())
	campaign.perks = VillagePerks.new(village, store)
	var perfect := campaign.complete(0, true, 1)
	expect_true(perfect.perk_name.contains("Lantern light"))
	var flawed := campaign.complete(1, false, 1)
	expect_false(flawed.perk_name.contains("Lantern light"), "only perfect solves")
	var replay := campaign.complete(0, true, 1)
	expect_false(replay.perk_name.contains("Lantern light"), "only first solves: replays can't farm it")


func test_finishing_an_area_pays_two_lamps_once() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var bank := FakeBank.new()
	bank.puzzles = [small_puzzle(), small_puzzle()]
	var campaign := Campaign.new("village", bank, Progress.new(store), wallet, EconomyRules.new())
	campaign.area_lamps = 2
	campaign.area_name = "Mosswick Village"
	expect_eq(campaign.complete(0, false, 1).area_done, "", "one level left")
	var last := campaign.complete(1, false, 1)
	expect_eq(last.area_done, "Mosswick Village")
	expect_eq(wallet.lamps, 2)
	expect_eq(campaign.complete(1, true, 1).area_done, "", "a replay doesn't finish it again")
	expect_eq(wallet.lamps, 2)


func test_free_lamps_come_only_from_ads_areas_and_weekends() -> void:
	var rules := EconomyRules.from_dict(Catalog.read_json("res://data/economy.json"))
	expect_eq(rules.lamps_per_day, 0, "no daily login lamp")
	for entry: Array in rules.gift_table:
		expect_true(entry[1] != "lamps", "the mystery gift never holds lamps")
	for entry: Array in rules.week_gifts:
		expect_true(entry[0] != "lamps", "the week's calendar never holds lamps")
	expect_eq(rules.area_lamps, 2)
	expect_eq(rules.weekend_lamps, 2)
	for building in Building.list_from(Catalog.read_json("res://data/buildings.json")):
		expect_eq(building.gift_lamps, 0, "%s gives acorns, not lamps" % building.id)


func test_a_fifteen_day_daily_streak_pays_a_lamp() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var bank := FakeBank.new()
	bank.puzzles = [small_puzzle(), small_puzzle()]
	var clock := FixedClock.new(DAY * 86400)
	var daily := DailyPuzzles.new(store, clock, wallet, EconomyRules.new(), bank)
	var paid := 0
	for i in 30:
		var report := daily.complete(daily.today(), false)
		paid += report.streak_lamps
		if i == 14:
			expect_eq(report.streak_lamps, 1, "day 15 of the streak")
		clock.unix += 86400
	expect_eq(paid, 2, "days 15 and 30")
	expect_eq(wallet.lamps, 2)
	clock.unix -= 86400
	expect_eq(daily.complete(daily.today(), false).streak_lamps, 0, "solving today again pays nothing")
