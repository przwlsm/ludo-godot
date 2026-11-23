extends MossTestSuite
## Wallet, progress, preferences, campaign and hints, including saves that were
## corrupted or edited by hand.


func test_wallet_starts_with_lamps_and_saves() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 5)
	wallet.earn_acorns(30)
	expect_true(wallet.spend_lamp())
	var again := Wallet.new(store, 5)
	expect_eq(again.acorns, 30)
	expect_eq(again.lamps, 4)


func test_wallet_refuses_overspending_and_negative_amounts() -> void:
	var wallet := Wallet.new(MemoryStore.new(), 0)
	expect_false(wallet.spend_lamp())
	wallet.earn_acorns(10)
	expect_false(wallet.spend_acorns(11))
	expect_false(wallet.spend_acorns(-50))
	wallet.earn_acorns(-100)
	expect_eq(wallet.acorns, 10)


func test_wallet_ignores_a_tampered_save() -> void:
	var store := MemoryStore.new()
	store.save_dict(Wallet.KEY, {"acorns": -500, "lamps": "99999"})
	var wallet := Wallet.new(store, 5)
	expect_eq(wallet.acorns, 0)
	expect_eq(wallet.lamps, 5)
	store.save_dict(Wallet.KEY, {"acorns": 1e30, "lamps": 2.5})
	wallet = Wallet.new(store, 5)
	expect_eq(wallet.acorns, Wallet.MAX_AMOUNT)
	expect_eq(wallet.lamps, 5)


func test_wallet_caps_earnings() -> void:
	var wallet := Wallet.new(MemoryStore.new(), 0)
	wallet.earn_acorns(Wallet.MAX_AMOUNT)
	wallet.earn_acorns(Wallet.MAX_AMOUNT)
	expect_eq(wallet.acorns, Wallet.MAX_AMOUNT)


func test_progress_resumes_at_the_first_unsolved_level() -> void:
	var store := MemoryStore.new()
	var progress := Progress.new(store)
	progress.record("village", 0, true)
	progress.record("village", 1, false)
	var again := Progress.new(store)
	expect_eq(again.next_level("village", 10), 2)
	expect_true(again.is_perfect("village", 0))
	expect_false(again.is_perfect("village", 1))


func test_progress_ignores_bad_save_entries() -> void:
	var store := MemoryStore.new()
	store.save_dict(Progress.KEY, {"solved": {"village": [0, "x", -3, 1.5, 2], "../evil": [1]}, "perfect": "nope"})
	var progress := Progress.new(store)
	expect_eq(progress.solved_count("village"), 2)
	expect_eq(progress.solved_count("../evil"), 0)
	expect_false(progress.record("../evil", 0, false))


func test_preferences_accept_only_known_keys_and_types() -> void:
	var store := MemoryStore.new()
	store.save_dict(Preferences.KEY, {"auto_mark": "yes", "board_theme": 42, "admin": true})
	var prefs := Preferences.new(store)
	expect_true(prefs.flag("auto_mark"))
	expect_eq(prefs.text("board_theme"), Preferences.DEFAULTS["board_theme"])
	prefs.set_value("admin", true)
	prefs.set_value("haptics", "off")
	expect_false(prefs.flag("admin"))
	expect_true(prefs.flag("haptics"))
	prefs.set_value("haptics", false)
	expect_false(Preferences.new(store).flag("haptics"))


func test_campaign_pays_once_per_level() -> void:
	var wallet := Wallet.new(MemoryStore.new(), 0)
	var campaign := Campaign.new("village", _Bank.new(small_puzzle().with_grade(2, 9)), Progress.new(MemoryStore.new()), wallet, EconomyRules.from_dict({}))
	var first := campaign.complete(0, true)
	expect_eq(first.acorns, 23)  # 15 + 50% rounded
	expect_eq(first.chapter_bonus, 100, "the last level closes the chapter")
	var replay := campaign.complete(0, true)
	expect_eq(replay.total(), 0)
	expect_eq(wallet.acorns, 123)


func test_campaign_rejects_unknown_levels() -> void:
	var wallet := Wallet.new(MemoryStore.new(), 0)
	var campaign := Campaign.new("village", _Bank.new(small_puzzle()), Progress.new(MemoryStore.new()), wallet, EconomyRules.from_dict({}))
	expect_eq(campaign.complete(7, true).total(), 0)
	expect_eq(campaign.complete(-1, true).total(), 0)
	expect_eq(wallet.acorns, 0)


func test_hints_point_out_mistakes_first() -> void:
	var service := _hints(3)
	var hint := service.take(board(small_puzzle(), [0]))
	expect_eq(hint.kind, Hint.MISTAKE)
	expect_eq(hint.remove, PackedInt32Array([0]))


func test_hints_explain_a_deduction() -> void:
	var hint := _hints(3).take(BoardState.new(small_puzzle()))
	expect_eq(hint.kind, Hint.DEDUCTION)
	expect_true(hint.reason != "")


func test_no_lamp_no_hint_and_nothing_spent() -> void:
	var wallet := Wallet.new(MemoryStore.new(), 0)
	var strategies: Array[HintStrategy] = [MistakeHint.new()]
	var service := HintService.new(strategies, wallet)
	expect_null(service.take(board(small_puzzle(), [0])))
	expect_eq(wallet.lamps, 0)


func test_a_hint_costs_one_lamp() -> void:
	var wallet := Wallet.new(MemoryStore.new(), 2)
	var strategies: Array[HintStrategy] = [MistakeHint.new(), DeductionHint.new(HumanSolver.standard())]
	HintService.new(strategies, wallet).take(BoardState.new(small_puzzle()))
	expect_eq(wallet.lamps, 1)


func test_daily_lamp_once_per_day() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var day := DailyLamp.SECONDS_PER_DAY
	expect_eq(DailyLamp.new(store, FixedClock.new(day * 100), wallet).claim(), 0, "first launch pays nothing extra")
	expect_eq(DailyLamp.new(store, FixedClock.new(day * 100 + 3600), wallet).claim(), 0, "same day")
	expect_eq(DailyLamp.new(store, FixedClock.new(day * 101), wallet).claim(), 1, "next day")
	expect_eq(wallet.lamps, 1)


func test_daily_lamp_cannot_be_farmed_with_the_clock() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var day := DailyLamp.SECONDS_PER_DAY
	DailyLamp.new(store, FixedClock.new(day * 100), wallet).claim()
	DailyLamp.new(store, FixedClock.new(day * 101), wallet).claim()
	for i in 5:
		DailyLamp.new(store, FixedClock.new(day * 99), wallet).claim()
		DailyLamp.new(store, FixedClock.new(day * 101), wallet).claim()
	expect_eq(wallet.lamps, 1)


func test_peek_is_free_and_pay_charges_once() -> void:
	var wallet := Wallet.new(MemoryStore.new(), 1)
	var strategies: Array[HintStrategy] = [DeductionHint.new(HumanSolver.standard())]
	var service := HintService.new(strategies, wallet)
	expect_true(service.peek(BoardState.new(small_puzzle())) != null)
	expect_eq(wallet.lamps, 1, "peek costs nothing")
	expect_true(service.pay())
	expect_false(service.pay(), "no lamp left")
	expect_eq(wallet.lamps, 0)


func test_patterns_setting_defaults_off() -> void:
	var prefs := Preferences.new(MemoryStore.new())
	expect_false(prefs.flag("region_patterns"))
	prefs.set_value("region_patterns", true)
	expect_true(prefs.flag("region_patterns"))


func _hints(lamps: int) -> HintService:
	var strategies: Array[HintStrategy] = [MistakeHint.new(), DeductionHint.new(HumanSolver.standard()), RevealHint.new()]
	return HintService.new(strategies, Wallet.new(MemoryStore.new(), lamps))


class _Bank extends PuzzleBank:
	var _only: Puzzle

	func _init(only: Puzzle) -> void:
		_only = only

	func level_count(_pool: String) -> int:
		return 1

	func puzzle(_pool: String, level: int) -> Puzzle:
		return _only if level == 0 else null


func test_preferences_save_only_what_the_player_changed() -> void:
	var store := MemoryStore.new()
	var prefs := Preferences.new(store)
	prefs.set_value("onboarded", true)
	expect_eq(store.load_dict(Preferences.KEY), {"onboarded": true}, "defaults stay unsaved, so a new default reaches this player")
