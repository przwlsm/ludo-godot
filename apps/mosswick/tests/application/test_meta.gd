extends MossTestSuite
## Village restoration, the daily puzzle and its streak, and the economy and
## shop data, including saves and data files edited by hand.

const DAY := 20_000  # a day number; its unix time is DAY * 86400


class FakeBank:
	extends PuzzleBank

	var puzzles: Array = []

	func level_count(_pool: String) -> int:
		return puzzles.size()

	func puzzle(_pool: String, level: int) -> Puzzle:
		return puzzles[level] if level >= 0 and level < puzzles.size() else null


func _buildings() -> Array[Building]:
	return Building.list_from({"buildings": [
		{"id": "cottage", "name": "Cottage", "cost": 100, "styles": [{"id": "a", "name": "A"}, {"id": "b", "name": "B", "cost": 50}]},
		{"id": "tower", "name": "Tower", "cost": 300, "opens": "observatory"},
	]})


func _daily(store: KeyValueStore, clock: FixedClock, wallet: Wallet) -> DailyPuzzles:
	var bank := FakeBank.new()
	bank.puzzles = [small_puzzle(), small_puzzle()]
	return DailyPuzzles.new(store, clock, wallet, EconomyRules.new(), bank)


# ---------- buildings ----------

func test_building_data_is_checked() -> void:
	expect_null(Building.from_dict({"id": "x y", "name": "Bad", "cost": 10}))
	expect_null(Building.from_dict({"id": "ok"}), "a name is required")
	var odd := Building.from_dict({"id": "ok", "name": "Ok", "cost": 10, "opens": "../x", "styles": [{"id": "a", "name": "A", "cost": 999}, {"id": "a", "name": "Dup"}, "junk", {"id": "b", "name": "B", "cost": -1}]})
	expect_eq(odd.opens, "")
	expect_eq(odd.styles.size(), 2, "duplicates and junk are dropped")
	expect_eq(odd.styles[0][2], 0, "the first style is always free")
	expect_eq(odd.styles[1][2], 0, "a negative cost is clamped")
	expect_eq(Building.from_dict({"id": "plain", "name": "P", "cost": 1}).default_style(), "plain")


func test_shipped_buildings_load() -> void:
	var list := Building.list_from(Catalog.read_json("res://data/buildings.json"))
	expect_true(list.size() >= 4)
	for building in list:
		expect_eq(building.styles.size(), 3, "%s has three styles" % building.id)


# ---------- restoration ----------

## A village whose chapters are solved as `solved` says (index -> count).
func _village(store: KeyValueStore, wallet: Wallet, solved: Dictionary) -> Restoration:
	var village := Restoration.new(store, wallet, _buildings())
	village.solved_in = func(index: int) -> int: return solved.get(index, 0)
	return village


func test_every_puzzle_clears_the_moss() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var solved := {}
	var village := _village(store, wallet, solved)
	expect_eq(village.goal().name, "Cottage")
	expect_eq(village.moss_of("cottage"), 1.0, "all moss before any puzzle")
	solved[0] = 7
	expect_eq(village.goal().solved, 7)
	expect_true(is_equal_approx(village.moss_of("cottage"), 0.3), "each solve clears some")
	expect_true(village.sync().is_empty(), "not yet: 3 more")
	solved[1] = 10
	expect_true(village.sync().is_empty(), "in order: the tower waits for the cottage")
	solved[0] = 10
	var fresh := village.sync()
	expect_eq(fresh.size(), 2, "the cottage, then the tower already solved")
	expect_true(village.opens_district("observatory"))
	expect_true(village.sync().is_empty(), "only once")
	expect_null(village.next_building())
	expect_eq(wallet.acorns, 0, "restoring costs nothing")


func test_styles_are_bought_once_and_saved() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	wallet.earn_acorns(200)
	var solved := {}
	var village := _village(store, wallet, solved)
	expect_false(village.choose_style("cottage", "b"), "not restored yet")
	solved[0] = Restoration.PUZZLES_EACH
	village.sync()
	expect_true(village.choose_style("cottage", "b"), "a style still costs acorns (restoring is free)")
	expect_eq(wallet.acorns, 150)
	expect_true(village.choose_style("cottage", "a"))
	expect_true(village.choose_style("cottage", "b"), "owned: free to wear again")
	expect_eq(wallet.acorns, 150)
	var again := Restoration.new(store, wallet, _buildings())
	expect_true(again.is_restored("cottage"))
	expect_eq(again.chosen_style("cottage"), "b")


func test_restoration_ignores_a_tampered_save() -> void:
	var store := MemoryStore.new()
	store.save_dict(Restoration.KEY, {"restored": ["castle", 7], "owned": {"cottage": ["b", "gold"]}, "chosen": {"cottage": "gold", "tower": 3}})
	var village := Restoration.new(store, Wallet.new(store, 0), _buildings())
	expect_eq(village.restored_count(), 0)
	expect_true(village.owns_style("cottage", "b"))
	expect_false(village.owns_style("cottage", "gold"))
	expect_eq(village.chosen_style("cottage"), "a")
	expect_eq(village.chosen_style("tower"), "plain")


# ---------- daily ----------

func test_daily_pays_today_once_with_streak() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var clock := FixedClock.new(DAY * 86400 + 3600)
	var daily := _daily(store, clock, wallet)
	expect_eq(daily.today(), DAY)
	expect_eq(daily.complete(DAY - 1, false).total(), 0, "yesterday never pays")
	expect_eq(daily.complete(DAY, false).total(), 30)
	expect_eq(daily.complete(DAY, false).total(), 0, "a replay pays nothing")
	clock.unix += 86400
	var report := daily.complete(DAY + 1, false)
	expect_eq(report.acorns, 35, "+5 for a 2-day streak")
	expect_eq(daily.streak(), 2)


func test_daily_cant_be_paid_again_by_moving_the_date() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var clock := FixedClock.new(DAY * 86400)
	var daily := _daily(store, clock, wallet)
	expect_true(daily.complete(DAY, false).total() > 0)
	# Far forward (past the kept history) and solve, then back again.
	clock.unix = (DAY + DailyPuzzles.KEEP_DAYS + 1) * 86400
	expect_true(daily.complete(DAY + DailyPuzzles.KEEP_DAYS + 1, false).total() > 0)
	clock.unix = DAY * 86400
	var reloaded := _daily(store, clock, wallet)
	expect_eq(reloaded.complete(DAY, false).total(), 0, "an old day never pays twice")
	clock.unix = (DAY + 5) * 86400
	expect_eq(reloaded.complete(DAY + 5, false).total(), 0, "nor any day before the latest paid")


func test_daily_streak_breaks_unless_a_freeze_covers_it() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var clock := FixedClock.new(DAY * 86400)
	var daily := _daily(store, clock, wallet)
	daily.complete(DAY, false)
	clock.unix += 2 * 86400  # one day missed
	daily.refresh()
	expect_eq(daily.streak(), 0)
	wallet.earn_acorns(1000)
	expect_true(daily.buy_freeze())
	daily.refresh()
	expect_true(daily.is_frozen(DAY + 1))
	expect_eq(daily.freezes(), 0)
	expect_eq(daily.streak(), 2, "solved day + frozen day")
	expect_true(daily.buy_freeze())
	expect_true(daily.buy_freeze())
	expect_false(daily.buy_freeze(), "at most two held")


func test_daily_milestone_pays_once_per_month() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var first := DailyPuzzles.day_of(2026, 11, 1)
	var clock := FixedClock.new(first * 86400)
	var daily := _daily(store, clock, wallet)
	var bonus := 0
	for i in 7:
		clock.unix = (first + i) * 86400
		bonus += daily.complete(first + i, false).chapter_bonus
	expect_eq(bonus, 50, "the 7-day chest")
	expect_true(daily.milestone_claimed(first, 7))
	expect_eq(daily.solved_in_month(first + 3), 7)


func test_daily_ignores_a_tampered_save() -> void:
	var store := MemoryStore.new()
	store.save_dict(DailyPuzzles.KEY, {"solved": [-4, "x", 99_999_999], "freezes": 50, "claimed": [12, "a".repeat(40)]})
	var daily := _daily(store, FixedClock.new(DAY * 86400), Wallet.new(store, 0))
	expect_eq(daily.freezes(), DailyPuzzles.MAX_FREEZES, "clamped to the most a player can hold")
	expect_eq(daily.streak(), 0)


func test_calendar_dates_round_trip() -> void:
	var day := DailyPuzzles.day_of(2026, 11, 21)
	var date := DailyPuzzles.date_of(day)
	expect_eq(date.year, 2026)
	expect_eq(date.month, 11)
	expect_eq(date.day, 21)
	expect_eq(date.weekday, 6, "21 Nov 2026 is a Saturday")


# ---------- economy and shop data ----------

func test_economy_daily_numbers_are_capped() -> void:
	var rules := EconomyRules.from_dict({"daily_reward": 99_999_999, "streak_freeze_cost": 0, "daily_milestones": [[7, 10], [3, 5], [40, 1], "x", [14, 20]]})
	expect_eq(rules.daily_reward, EconomyRules.MAX_REWARD, "clamped")
	expect_eq(rules.streak_freeze_cost, 1, "never free")
	expect_eq(rules.daily_milestones, [[7, 10], [14, 20]])
	var plain := EconomyRules.new()
	expect_eq(plain.daily_pay(1), 30)
	expect_eq(plain.daily_pay(100), 80, "streak bonus capped at +50")


func test_products_are_checked() -> void:
	expect_null(ProductInfo.from_dict({"id": "x", "section": "weapons", "title": "Sword"}))
	var list := ProductInfo.list_from(Catalog.read_json("res://data/store.json"))
	expect_true(list.size() >= 5)
	for product in list:
		expect_true(product.price != "", "%s has a price label" % product.id)


func test_offline_billing_never_sells() -> void:
	var billing := OfflineBilling.new()
	expect_false(billing.is_available())
	var failures := []
	billing.failed.connect(func(id: String, _reason: String) -> void: failures.append(id))
	billing.purchase("remove_ads")
	expect_eq(failures, ["remove_ads"])
