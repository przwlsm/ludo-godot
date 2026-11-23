extends TestSuite
## Every shipped puzzle (spec §14 M0): valid, unique, and solvable by logic at
## the band it claims.

const POOLS := ["village"]


func test_every_shipped_puzzle_is_unique_and_graded() -> void:
	var grader := DifficultyGrader.new(HumanSolver.standard())
	for pool: String in POOLS:
		var path := "res://data/puzzles/%s.txt" % pool
		expect_true(FileAccess.file_exists(path), "%s is missing; run npm run bank" % path)
		var bank := FilePuzzleBank.new()
		var count := bank.level_count(pool)
		expect_true(count >= 10, "%s has %d levels" % [pool, count])
		for level in count:
			var puzzle := bank.puzzle(pool, level)
			expect_eq(SolutionCounter.count(puzzle, 2), 1, "%s %d is not unique" % [pool, level])
			var graded := grader.grade(puzzle)
			expect_true(graded != null, "%s %d needs guessing" % [pool, level])
			if graded != null:
				expect_eq(graded.band, puzzle.band, "%s %d band" % [pool, level])
				expect_eq(graded.solution, puzzle.solution, "%s %d solution" % [pool, level])


func test_bank_rejects_bad_pool_names() -> void:
	var bank := FilePuzzleBank.new()
	expect_eq(bank.level_count("../../project"), 0)
	expect_null(bank.puzzle("village", -1))
	expect_null(bank.puzzle("village", 1_000_000))


## The daily pool is large, so a spread of it is proven here; the bank tool
## proves every line before it writes the file.
func test_daily_pool_is_unique_medium_and_follows_the_week() -> void:
	var bank := FilePuzzleBank.new()
	var count := bank.level_count("daily")
	expect_true(count >= 364 and count % 7 == 0, "daily pool has %d puzzles" % count)
	var sizes := [7, 8, 8, 7, 6, 6, 7]
	for level in range(0, count, 41):
		var puzzle := bank.puzzle("daily", level)
		expect_true(puzzle != null, "daily %d decodes" % level)
		if puzzle == null:
			continue
		expect_eq(puzzle.size, sizes[level % 7], "daily %d size" % level)
		expect_true(puzzle.band >= 1 and puzzle.band <= 3, "daily %d band" % level)
		expect_eq(SolutionCounter.count(puzzle, 2), 1, "daily %d is not unique" % level)


## The puzzle banks are plain .txt files, so an export filter could silently
## leave them out of the APK ("This level could not be loaded" on the phone).
func test_export_presets_ship_the_puzzle_banks() -> void:
	var presets := ConfigFile.new()
	expect_eq(presets.load("res://export_presets.cfg"), OK)
	for section in presets.get_sections():
		if not section.ends_with(".0") or not section.begins_with("preset."):
			continue
		var include := str(presets.get_value(section, "include_filter", ""))
		expect_true(include.contains("data/*"), "%s exports data/" % section)
		for pattern in str(presets.get_value(section, "exclude_filter", "")).split(",", false):
			for bank in ["data/puzzles/village.txt", "data/puzzles/daily.txt"]:
				expect_false(bank.match(pattern.strip_edges()), "%s excludes %s via %s" % [section, bank, pattern])
