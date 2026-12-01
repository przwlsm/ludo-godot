extends MossTestSuite
## Journeys: a journey counts once, only when every area is solved; its badge;
## the next journey starts the areas over with the boards turned; and a
## turned board keeps its one solution.


class FakeBank:
	extends PuzzleBank

	var puzzles: Array = []

	func level_count(_pool: String) -> int:
		return puzzles.size()

	func puzzle(_pool: String, level: int) -> Puzzle:
		return puzzles[level] if level >= 0 and level < puzzles.size() else null


func _journeys(store: KeyValueStore, progress: Progress, wallet: Wallet) -> Journeys:
	var journeys := Journeys.new(store, progress, wallet, 500)
	journeys.set_areas([["village", 2], ["observatory", 1]])
	return journeys


func _solve_all(progress: Progress) -> void:
	progress.record("village", 0, false, 1)
	progress.record("village", 1, false, 1)
	progress.record("observatory", 0, false, 1)


func test_a_turned_board_keeps_its_one_solution() -> void:
	# Real levels: a 5×5 from the Village and a 9×9 from the end of it.
	var bank := FilePuzzleBank.new()
	for level: int in [0, 149]:
		_check_turns(bank.puzzle("village", level))


func _check_turns(puzzle: Puzzle) -> void:
	expect_true(puzzle != null)
	if puzzle == null:
		return
	for turn in 8:
		var turned := puzzle.transformed(turn)
		expect_eq(turned.solution.size(), puzzle.solution.size())
		expect_eq(SolutionCounter.count(turned, 2), 1, "turn %d: still one solution" % turn)
		expect_eq(turned.band, puzzle.band, "the grade stays")
	expect_true(puzzle.transformed(1).regions != puzzle.regions, "it looks different")
	expect_eq(puzzle.transformed(8).regions, puzzle.regions, "eight turns come round")


func test_a_journey_counts_once_when_every_area_is_solved() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var progress := Progress.new(store)
	var journeys := _journeys(store, progress, wallet)
	progress.record("village", 0, false, 1)
	expect_false(journeys.can_finish(), "not every level yet")
	expect_eq(journeys.finish(), [], "nothing to count")
	_solve_all(progress)
	expect_true(journeys.can_finish())
	var badge := journeys.finish()
	expect_eq(badge[1], "bronze", "the first badge")
	expect_eq(wallet.acorns, 500)
	expect_eq(journeys.finish(), [], "only once")
	expect_eq(wallet.acorns, 500)
	expect_true(journeys.has_badge("bronze"))
	expect_false(journeys.has_badge("silver"))


func test_the_next_journey_starts_the_areas_over_and_turns_the_boards() -> void:
	var store := MemoryStore.new()
	var wallet := Wallet.new(store, 0)
	var progress := Progress.new(store)
	var journeys := _journeys(store, progress, wallet)
	expect_false(journeys.start_next(), "finish this one first")
	progress.record("daily_like", 3, false, 1)
	_solve_all(progress)
	journeys.finish()
	expect_eq(journeys.turn(), 0, "the first journey shows boards as made")
	expect_true(journeys.start_next())
	expect_eq(journeys.lap(), 2)
	expect_eq(progress.solved_count("village"), 0, "the areas start over")
	expect_eq(progress.solved_count("daily_like"), 1, "other pools are kept")
	expect_true(journeys.turn() != 0, "the boards are turned")
	var bank := FakeBank.new()
	bank.puzzles = [small_puzzle()]
	var campaign := Campaign.new("village", bank, progress, wallet, EconomyRules.new())
	campaign.journey_turn = journeys.turn
	expect_eq(campaign.puzzle(0).regions, small_puzzle().transformed(journeys.turn()).regions)
	var again := Journeys.new(store, progress, wallet, 500)
	expect_eq(again.lap(), 2, "kept after a restart")
	expect_eq(again.finished_count(), 1)


func test_an_edited_save_cannot_skip_journeys() -> void:
	var store := MemoryStore.new()
	store.save_dict(Journeys.KEY, {"done": 0, "lap": 9})
	var journeys := Journeys.new(store, Progress.new(store), Wallet.new(store, 0), 500)
	expect_eq(journeys.lap(), 1, "no journey past the next unfinished one")
