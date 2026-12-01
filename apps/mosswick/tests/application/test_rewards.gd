extends MossTestSuite
## The "one more puzzle" hooks: the mystery gift, rewarded ads, best times
## and the next building to save for.


## Always rolls the same number.
class FixedRandom:
	extends RandomProvider
	var roll := 1

	func next_int(min_inclusive: int, max_inclusive: int) -> int:
		return clampi(roll, min_inclusive, max_inclusive)


## An ad that is ready and is (or isn't) watched to the end.
class FakeAds:
	extends RewardedAds
	var ready := true
	var watched := true
	var shown := 0

	func available() -> bool:
		return ready

	func show_ad(_placement: String) -> bool:
		shown += 1
		return watched


func _economy() -> EconomyRules:
	return EconomyRules.from_dict({"gift_every": 3, "gift_table": [[1, "acorns", 40], [1, "lamps", 2]], "ad_doubles_per_day": 2, "lamps_per_ad": 1, "ad_lamps_per_day": 2})


func _first_solve(acorns := 20) -> SolveReport:
	return SolveReport.new(acorns, 0, true)


func test_a_gift_opens_every_few_new_solves() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var random := FixedRandom.new()
	var box := GiftBox.new(store, wallet, random, _economy())
	for i in 2:
		var report := _first_solve()
		GiftBox.count_into(box, report)
		expect_true(report.gift.is_empty())
		expect_eq(report.gift_count, i + 1)
		expect_eq(report.gift_every, 3)
	var third := _first_solve()
	GiftBox.count_into(box, third)
	expect_eq(third.gift, {"kind": "acorns", "amount": 40})
	expect_eq(third.gift_count, 0, "the pips start again")
	expect_eq(wallet.acorns, 40, "the gift is paid at once")
	random.roll = 2
	for i in 3:
		GiftBox.count_into(box, _first_solve())
	expect_eq(wallet.lamps, 2, "the second roll picks the lamps")


func test_replays_never_count_towards_a_gift() -> void:
	var store := MemoryStore.new()
	var box := GiftBox.new(store, Wallet.new(store, 0), FixedRandom.new(), _economy())
	for i in 10:
		GiftBox.count_into(box, SolveReport.new(0, 0, false))
	expect_eq(box.count(), 0)


func test_the_gift_count_survives_and_is_checked() -> void:
	var store := MemoryStore.new()
	var box := GiftBox.new(store, Wallet.new(store, 0), FixedRandom.new(), _economy())
	box.count_solve()
	expect_eq(GiftBox.new(store, Wallet.new(store, 0), FixedRandom.new(), _economy()).count(), 1)
	store.save_dict(GiftBox.KEY, {"count": 9999})
	expect_eq(GiftBox.new(store, Wallet.new(store, 0), FixedRandom.new(), _economy()).count(), 2, "an edited count is held in range")
	store.save_dict(GiftBox.KEY, {"count": "lots"})
	expect_eq(GiftBox.new(store, Wallet.new(store, 0), FixedRandom.new(), _economy()).count(), 0, "a count of the wrong type is dropped")


func test_a_watched_ad_doubles_a_solve_once() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var ads := FakeAds.new()
	var rewards := AdRewards.new(ads, wallet, store, FixedClock.new(1_000_000), _economy(), GiftBox.new(store, wallet, FixedRandom.new(), _economy()))
	var report := _first_solve(25)
	expect_true(rewards.can_double(report))
	expect_eq(await rewards.watch_to_double(report), 25)
	expect_eq(wallet.acorns, 25)
	expect_false(rewards.can_double(report), "each solve doubles once")
	expect_eq(await rewards.watch_to_double(report), 0)
	expect_eq(ads.shown, 1)
	expect_false(rewards.can_double(SolveReport.new(0, 0, false)), "a replay paying nothing has nothing to double")


func test_an_ad_cut_short_pays_nothing() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var ads := FakeAds.new()
	ads.watched = false
	var rewards := AdRewards.new(ads, wallet, store, FixedClock.new(1_000_000), _economy(), GiftBox.new(store, wallet, FixedRandom.new(), _economy()))
	var report := _first_solve(25)
	expect_eq(await rewards.watch_to_double(report), 0)
	expect_eq(wallet.acorns, 0)
	expect_true(rewards.can_double(report), "the offer stays after a skipped ad")
	expect_eq(await rewards.watch_for_lamp(), 0)
	expect_eq(wallet.lamps, 0)


func test_ad_rewards_have_daily_caps() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var ads := FakeAds.new()
	var clock := FixedClock.new(1_000_000)
	var gifts := GiftBox.new(store, wallet, FixedRandom.new(), _economy())
	var rewards := AdRewards.new(ads, wallet, store, clock, _economy(), gifts)
	for i in 3:
		await rewards.watch_for_lamp()
	expect_eq(wallet.lamps, 2, "two lamp ads a day")
	expect_eq(await rewards.watch_to_double(_first_solve(10)), 10)
	var gift := {"kind": "acorns", "amount": 40}
	expect_eq(await rewards.watch_to_double_gift(gift), 40)
	expect_false(rewards.can_double(_first_solve(10)), "doubles share one daily cap")
	var tomorrow := AdRewards.new(ads, wallet, store, FixedClock.new(1_000_000 + 86400), _economy(), gifts)
	expect_true(tomorrow.can_give_lamp() and tomorrow.can_double(_first_solve(10)), "a new day, new ads")


func test_no_ad_ready_means_no_offer() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var ads := FakeAds.new()
	ads.ready = false
	var rewards := AdRewards.new(ads, wallet, store, FixedClock.new(0), _economy(), GiftBox.new(store, wallet, FixedRandom.new(), _economy()))
	expect_false(rewards.can_give_lamp())
	expect_false(rewards.can_double(_first_solve()))
	expect_eq(await rewards.watch_for_lamp(), 0)
	expect_eq(ads.shown, 0)


func test_best_times_are_kept_and_checked() -> void:
	var store := MemoryStore.new()
	var progress := Progress.new(store)
	expect_eq(progress.record_time("village", 4, 90), 0)
	expect_eq(progress.record_time("village", 4, 120), 90, "a slower solve keeps the best")
	expect_eq(progress.record_time("village", 4, 75), 90)
	expect_eq(Progress.new(store).best_time("village", 4), 75, "best times are saved")
	store.save_dict(Progress.KEY, {"best": {"village": {"4": -3, "5": 999999, "x": 10, "6": "fast"}}})
	var checked := Progress.new(store)
	expect_eq(checked.best_time("village", 4), 0, "a negative time is dropped")
	expect_eq(checked.best_time("village", 5), 86400, "a huge time is held to a day, which any real solve beats")
	expect_eq(checked.best_time("village", 6), 0, "a time of the wrong type is dropped")


func test_gift_tables_from_data_are_checked() -> void:
	var rules := EconomyRules.from_dict({"gift_table": [[10, "acorns", 99999], [0, "lamps", 1], [5, "gems", 3], "junk", [7, "lamps", 2]]})
	expect_eq(rules.gift_table, [[7, "lamps", 2]])
	expect_eq(EconomyRules.from_dict({"gift_every": 0}).gift_every, 2)
	expect_eq(rules.puzzles_for(100, 2), 7, "100 acorns at 15 a medium solve")
	expect_eq(rules.puzzles_for(0, 2), 0)


func test_the_week_calendar_pays_once_a_day_and_never_resets() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var day := 86400
	var economy := EconomyRules.new()
	var gifts := WeekGifts.new(store, FixedClock.new(day * 20000), wallet, economy)
	expect_true(gifts.ready())
	expect_eq(gifts.claim(), {"kind": "acorns", "amount": 20, "day": 1})
	expect_false(gifts.ready(), "one gift a day")
	expect_eq(gifts.claim(), {})
	var later := WeekGifts.new(store, FixedClock.new(day * 20005), wallet, economy)
	expect_eq(later.step(), 1, "five days away: the calendar waits on day 2")
	expect_eq(int(later.claim().day), 2)
	var back := WeekGifts.new(store, FixedClock.new(day * 20003), wallet, economy)
	expect_false(back.ready(), "turning the clock back collects nothing")


func test_day_seven_comes_round_again() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var economy := EconomyRules.new()
	for i in 8:
		WeekGifts.new(store, FixedClock.new(86400 * (20000 + i)), wallet, economy).claim()
	expect_eq(WeekGifts.new(store, FixedClock.new(86400 * 20008), wallet, economy).step(), 1, "after day 7, day 1 again")
	expect_eq(wallet.acorns, 20 + 40 + 30 + 40 + 50 + 80 + 120 + 20)
	expect_eq(wallet.lamps, 0, "the calendar gives acorns, never lamps")


func test_week_gift_tables_from_data_are_checked() -> void:
	expect_eq(EconomyRules.from_dict({"week_gifts": [["acorns", 5]]}).week_gifts.size(), 7, "a short table keeps the default")
	var bad := [["acorns", 1], ["lamps", 1], ["acorns", 1], ["lamps", 99], ["acorns", 1], ["lamps", 1], ["acorns", 1]]
	expect_eq(EconomyRules.from_dict({"week_gifts": bad}).week_gifts[3], ["acorns", 40], "an out-of-range entry refuses the table")


func test_reminder_words() -> void:
	expect_eq(DailyReminder.message(6)[0], "Your 6-day streak")
	expect_eq(DailyReminder.message(0)[0], "Today's puzzle is ready")
