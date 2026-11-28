extends MossTestSuite
## Stars, achievements and outfits, Barnaby's book, stepping stones, Zen
## Garden and friends' daily times.


class OneBank:
	extends PuzzleBank
	var only: Puzzle

	func _init(p_only: Puzzle) -> void:
		only = p_only

	func level_count(_pool: String) -> int:
		return 1

	func puzzle(_pool: String, level: int) -> Puzzle:
		return only if level == 0 else null


class CountingSync:
	extends AchievementSync
	var sent: Array[String] = []

	func unlock(id: String) -> void:
		sent.append(id)


class FriendsGateway:
	extends AccountGateway
	var times: Variant = []
	var posted: Array = []
	var offline := false

	func configured() -> bool:
		return true

	func user() -> Dictionary:
		return {"id": "me"}

	func post_daily_time(day: int, seconds: int) -> NetReply:
		if offline:
			return NetReply.unavailable()
		posted.append([day, seconds])
		return NetReply.success({"result": "saved"})

	func friends_daily(_day: int) -> NetReply:
		return NetReply.success({"friends": 2, "times": times})


var _numbers := {}


# ---------- stars ----------

func test_target_times_grow_with_the_board() -> void:
	var rules := EconomyRules.from_dict({})
	expect_eq(rules.par_seconds(5, 1, 1), 65)
	expect_true(rules.par_seconds(8, 3, 1) > rules.par_seconds(8, 1, 1))
	expect_true(rules.par_seconds(10, 4, 2) > rules.par_seconds(10, 4, 1), "two per line gets more time")
	expect_eq(rules.stars_for(true, 30, 65), 3)
	expect_eq(rules.stars_for(false, 30, 65), 2)
	expect_eq(rules.stars_for(true, 0, 65), 2, "no time kept, no time star")
	expect_eq(rules.stars_for(false, 99, 65), 1)


func test_new_stars_on_a_replay_pay_once() -> void:
	var wallet := Wallet.new(MemoryStore.new(), 0)
	var store := MemoryStore.new()
	var campaign := Campaign.new("village", OneBank.new(small_puzzle().with_grade(1, 9)), Progress.new(store), wallet, EconomyRules.from_dict({}))
	var first := campaign.complete(0, false, 500)
	expect_eq(first.stars, 1)
	var paid := wallet.acorns
	var better := campaign.complete(0, true, 20)
	expect_eq(better.stars, 3)
	expect_eq(better.star_bonus, 10, "two new stars")
	expect_eq(wallet.acorns, paid + 10)
	var again := campaign.complete(0, true, 20)
	expect_eq(again.total(), 0, "stars already earned pay nothing")
	expect_eq(Progress.new(store).stars("village", 0), 3, "the best stars are saved")


func test_star_saves_are_checked() -> void:
	var store := MemoryStore.new()
	store.save_dict("progress", {"solved": {"village": [0, 1]}, "perfect": {"village": [1]}, "stars": {"village": {"0": 9, "1": 1, "x": 3, "-4": 3}, "../bad": {"0": 3}}})
	var progress := Progress.new(store)
	expect_eq(progress.stars("village", 0), 3, "an out-of-range count is capped")
	expect_eq(progress.stars("village", 1), 2, "a perfect solve is worth two at least")
	expect_eq(progress.stars("village", 2), 0, "an unsolved level has none")


# ---------- achievements and outfits ----------

func _achievements(store: MemoryStore, sync: AchievementSync = null) -> Achievements:
	var entries := Achievements.list_from({"achievements": [
		{"id": "first", "name": "First", "metric": "solved", "goal": 1},
		{"id": "streak", "name": "Streak", "metric": "streak", "goal": 7, "outfit": "observatory"},
		{"id": "zen", "name": "Zen", "metric": "zen", "goal": 2},
	]})
	return Achievements.new(entries, store, FixedClock.new(100), sync if sync != null else AchievementSync.new(), func() -> Dictionary: return _numbers)


func test_achievement_files_are_checked() -> void:
	var entries := Achievements.list_from({"achievements": [
		{"id": "ok", "metric": "solved", "goal": 3},
		{"id": "ok", "metric": "solved", "goal": 3},
		{"id": "bad metric", "metric": "solved", "goal": 3},
		{"id": "nope", "metric": "money", "goal": 3},
		{"id": "zero", "metric": "solved", "goal": 0},
		"junk",
	]})
	expect_eq(entries.size(), 1)


func test_goals_unlock_once_and_bring_outfits() -> void:
	var store := MemoryStore.new()
	var sync := CountingSync.new()
	var achievements := _achievements(store, sync)
	_numbers = {"solved": 0, "streak": 3}
	expect_eq(achievements.check().size(), 0)
	expect_eq(achievements.outfits(), ["village"] as Array[String])
	_numbers = {"solved": 4, "streak": 7}
	expect_eq(achievements.check().size(), 2)
	expect_eq(achievements.check().size(), 0, "nothing unlocks twice")
	expect_true(achievements.outfits().has("observatory"))
	expect_eq(Array(sync.sent), ["first", "streak"])
	expect_eq(achievements.take_unseen().size(), 2)
	expect_eq(achievements.take_unseen().size(), 0)
	var reloaded := _achievements(store)
	expect_true(reloaded.is_unlocked("streak"), "unlocks are saved")


func test_counters_kept_here_unlock_too() -> void:
	_numbers = {}
	var store := MemoryStore.new()
	var achievements := _achievements(store)
	achievements.bump("zen")
	expect_false(achievements.is_unlocked("zen"))
	achievements.bump("zen")
	expect_true(achievements.is_unlocked("zen"))
	achievements.bump("money")
	expect_eq(achievements.progress_of(achievements.list()[2]), 2)


# ---------- Barnaby's book ----------

func test_a_hint_writes_its_page_once() -> void:
	var store := MemoryStore.new()
	var book := Techniques.new(store, FixedClock.new(5))
	var state := BoardState.new(small_puzzle()).with_cell(1, CellState.PIECE)
	expect_true(book.learn(Hint.new(Hint.DEDUCTION, "neighbours"), state))
	expect_false(book.learn(Hint.new(Hint.DEDUCTION, "neighbours"), state), "a page is written once")
	expect_false(book.learn(Hint.new(Hint.REVEAL), state), "only reasoning gets a page")
	expect_false(book.learn(Hint.new(Hint.DEDUCTION, "made_up"), state))
	var again := Techniques.new(store, FixedClock.new(5))
	expect_eq(again.learned_count(), 1)
	var example := again.example("neighbours")
	expect_true(example != null and example.is_piece(1), "the board comes back as it was")


func test_bad_pages_are_dropped() -> void:
	var store := MemoryStore.new()
	store.save_dict("techniques", {
		"neighbours": {"puzzle": "5|1|1|1|zzzzz|1", "cells": "0"},
		"full_unit": {"puzzle": PuzzleCodec.encode(small_puzzle()), "cells": "0000"},
		"last_space": {"puzzle": PuzzleCodec.encode(small_puzzle()), "cells": "9".repeat(25)},
	})
	expect_eq(Techniques.new(store, FixedClock.new(0)).learned_count(), 0)


# ---------- stepping stones ----------

func test_stones_sit_only_where_no_piece_goes() -> void:
	var puzzle := small_puzzle()
	var stones := Stones.pick(puzzle, Stones.seed_of("lantern_garden", 3))
	expect_eq(stones.size(), 2)
	expect_eq(stones, Stones.pick(puzzle, Stones.seed_of("lantern_garden", 3)), "the same level, the same stones")
	for cell in stones:
		expect_false(puzzle.is_solution_cell(cell), "cell %d" % cell)
	var start := BoardState.new(puzzle)
	for cell in stones:
		start = start.with_cell(cell, CellState.MARK)
	var session := PuzzleSession.new(puzzle, start, stones)
	expect_true(session.is_locked(stones[0]))
	session.tap(stones[0])
	expect_eq(session.state.at(stones[0]), CellState.MARK, "a stone can't be changed")


# ---------- Zen Garden ----------

func test_zen_grows_a_unique_puzzle() -> void:
	var garden := ZenGarden.new(SeededRandom.new(7))
	var puzzle := garden.grow(6, 1)
	expect_true(puzzle != null)
	if puzzle != null:
		expect_eq(puzzle.size, 6)
		expect_eq(SolutionCounter.count(puzzle, 2), 1)


# ---------- friends' daily times ----------

func test_friend_times_are_checked_and_sorted() -> void:
	var gateway := FriendsGateway.new()
	gateway.times = [
		{"name": "Fern", "avatar": "observatory", "seconds": 140, "me": false},
		{"name": "You\n", "avatar": "hacked", "seconds": 95, "me": true},
		{"name": "Fake", "seconds": 1},
		"junk",
	]
	var reply: NetReply = await DailyFriends.new(gateway, MemoryStore.new()).board(20000)
	expect_true(reply.ok())
	var times: Array = reply.data.times
	expect_eq(times.size(), 2, "a 1-second time is refused")
	expect_eq(times[0].seconds, 95)
	expect_eq(times[0].avatar, "village", "an unknown avatar falls back")
	expect_eq(times[0].name, "You")


func test_a_time_that_could_not_be_sent_waits() -> void:
	var gateway := FriendsGateway.new()
	gateway.offline = true
	var store := MemoryStore.new()
	await DailyFriends.new(gateway, store).post(20000, 130)
	expect_eq(gateway.posted.size(), 0)
	gateway.offline = false
	var later := DailyFriends.new(gateway, store)
	await later.send_waiting()
	expect_eq(gateway.posted, [[20000, 130]])
	await later.send_waiting()
	expect_eq(gateway.posted.size(), 1, "sent once")


# ---------- settings ----------

func test_number_settings_are_range_checked() -> void:
	var store := MemoryStore.new()
	store.save_dict("preferences", {"zen_size": 99999, "zen_band": "two"})
	var preferences := Preferences.new(store)
	expect_eq(preferences.number("zen_size"), 1000)
	expect_eq(preferences.number("zen_band"), 1)
	preferences.set_value("zen_size", 6)
	expect_eq(Preferences.new(store).number("zen_size"), 6)
