extends SceneTree
## Builds a campaign puzzle bank (spec §3.5) and writes it to data/puzzles/.
##   npm run bank --workspace mosswick                      the Village campaign
##   npm run bank --workspace mosswick -- observatory       Observatory Hill
##   npm run bank --workspace mosswick -- lantern_garden    Lantern Garden
##   npm run bank --workspace mosswick -- daily             the daily pool (spec §6)
##   npm run bank --workspace mosswick -- daily 14          a short daily pool, for a test
##   npm run bank --workspace mosswick -- village_more      grow the Village: keeps its
##                                                          first 60 levels, adds VILLAGE_MORE
## Same seed and same generator, same bank. Every line is decoded and its
## uniqueness re-proven before the file is written, so a bad bank never ships.
## Regenerating a bank that has shipped changes its levels under players'
## progress, so do that only on purpose (the K = 2 generator change, for one,
## gives the Village different puzzles from the same seed).

const SEED := 20261121
const OUT := "res://data/puzzles/village.txt"
## One entry per chapter of 10: grid size and the hardest band allowed.
const CHAPTERS := [
	{"size": 5, "cap": 1},
	{"size": 6, "cap": 2},
	{"size": 6, "cap": 2},
	{"size": 7, "cap": 3},
	{"size": 7, "cap": 3},
	{"size": 8, "cap": 3},
]
## The Village grown to 150 levels (2026-11-29): its first 60 stay exactly as
## shipped (players' progress points at them), and these 9 chapters follow,
## from their own seed. A gentle climb for the first area: 7×7 to 9×9, at
## most Hard, with breathers, and no two-per-row (Observatory Hill has it).
const VILLAGE_KEEP := 60
const VILLAGE_MORE := {
	"seed": 20261130,
	"chapters": [
		{"size": 7, "cap": 2}, {"size": 8, "cap": 2}, {"size": 8, "cap": 3}, {"size": 8, "cap": 3},
		{"size": 7, "cap": 3}, {"size": 8, "cap": 3}, {"size": 9, "cap": 2}, {"size": 9, "cap": 3},
		{"size": 9, "cap": 3},
	],
}
## The 1.0 districts (spec §5.2, §5.3): 15 chapters of 10 each. Observatory
## Hill ends with two stars per row, column and region on 10×10 ("k": 2).
const DISTRICTS := {
	"observatory": {
		"seed": 20261123,
		"title": "Observatory Hill campaign",
		"chapters": [
			{"size": 7, "cap": 2}, {"size": 7, "cap": 2}, {"size": 8, "cap": 3}, {"size": 8, "cap": 3},
			{"size": 8, "cap": 3}, {"size": 9, "cap": 3}, {"size": 9, "cap": 3}, {"size": 9, "cap": 4},
			{"size": 10, "cap": 3}, {"size": 10, "cap": 4},
			{"size": 10, "cap": 4, "k": 2}, {"size": 10, "cap": 4, "k": 2}, {"size": 10, "cap": 4, "k": 2},
			{"size": 10, "cap": 4, "k": 2}, {"size": 10, "cap": 4, "k": 2},
		],
	},
	"lantern_garden": {
		"seed": 20261124,
		"title": "Lantern Garden campaign",
		"chapters": [
			{"size": 6, "cap": 2}, {"size": 6, "cap": 2}, {"size": 7, "cap": 2}, {"size": 7, "cap": 3},
			{"size": 7, "cap": 3}, {"size": 8, "cap": 3}, {"size": 8, "cap": 3}, {"size": 8, "cap": 3},
			{"size": 9, "cap": 3}, {"size": 9, "cap": 3}, {"size": 9, "cap": 4}, {"size": 9, "cap": 4},
			{"size": 10, "cap": 3}, {"size": 10, "cap": 4}, {"size": 10, "cap": 4},
		],
	},
}
## Sawtooth inside a chapter (spec §5): ramp up, peak, then an easy breather.
const SLOTS := [1, 1, 2, 1, 2, 2, 1, 2, 3, 1]

## Daily pool: Medium band, grid size by day number % 7 (day 0, 1970-01-01, was
## a Thursday): Thu 7, Fri 8, Sat 8, Sun 7, Mon 6, Tue 6, Wed 7.
const DAILY_SEED := 20261122
const DAILY_OUT := "res://data/puzzles/daily.txt"
const DAILY_COUNT := 728
const DAILY_SIZES := [7, 8, 8, 7, 6, 6, 7]
## Weekend Garden: three shaped puzzles (Easy, Medium, Hard) per weekend for
## a year, the shapes in data/shapes.json taking turns.
const SHAPES_SEED := 20261128
const SHAPES_OUT := "res://data/puzzles/shapes.txt"
const SHAPE_BANDS := [1, 2, 3]
const WEEKENDS := 52


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[0] == "shapes":
		_build_shapes()
		return
	if not args.is_empty() and args[0] == "daily":
		var count := DAILY_COUNT
		if args.size() > 1 and args[1].is_valid_int():
			count = clampi(args[1].to_int(), 7, 2000)
		_build_daily(count - count % 7)
		return
	if not args.is_empty() and args[0] == "village_more":
		var shipped := PackedStringArray()
		for line in FileAccess.get_file_as_string(OUT).split("
"):
			if line.strip_edges() != "" and not line.begins_with("#"):
				shipped.append(line.strip_edges())
		if shipped.size() < VILLAGE_KEEP:
			push_error("The Village bank has %d levels, expected at least %d" % [shipped.size(), VILLAGE_KEEP])
			quit(1)
			return
		var title := "Village campaign: levels 1-%d seed %d, levels %d-%d seed %d" % [VILLAGE_KEEP, SEED, VILLAGE_KEEP + 1, VILLAGE_KEEP + VILLAGE_MORE.chapters.size() * SLOTS.size(), VILLAGE_MORE.seed]
		_build_campaign(VILLAGE_MORE.chapters, VILLAGE_MORE.seed, OUT, title, shipped.slice(0, VILLAGE_KEEP))
		return
	if not args.is_empty() and DISTRICTS.has(args[0]):
		var district: Dictionary = DISTRICTS[args[0]]
		_build_campaign(district.chapters, district.seed, "res://data/puzzles/%s.txt" % args[0], district.title)
		return
	_build_campaign(CHAPTERS, SEED, OUT, "Village campaign")


## `kept`: levels already shipped, written first and unchanged (each is
## verified again).
func _build_campaign(chapters: Array, seed_value: int, out: String, title: String, kept := PackedStringArray()) -> void:
	var started := Time.get_ticks_msec()
	var grader := DifficultyGrader.new(HumanSolver.standard())
	var generator := PuzzleGenerator.new(SeededRandom.new(seed_value), grader)
	var header := "# %s. Generated by tools/generate_bank.gd. Do not edit by hand." % title if not kept.is_empty() else "# %s. Generated by tools/generate_bank.gd (seed %d). Do not edit by hand." % [title, seed_value]
	var lines := PackedStringArray([header])
	for line in kept:
		if not _verified(line):
			push_error("A shipped level failed verification: %s" % line)
			quit(1)
			return
		lines.append(line)
	for chapter_index in chapters.size():
		var chapter: Dictionary = chapters[chapter_index]
		var k: int = chapter.get("k", 1)
		for slot in SLOTS.size():
			# Two per row on 10×10 always grades Expert: ask for it straight away.
			var band: int = chapter.cap if k > 1 else mini(SLOTS[slot], chapter.cap)
			var puzzle := _make(generator, chapter.size, band, chapter.cap, k)
			if puzzle == null:
				push_error("Could not make a %dx%d puzzle for chapter %d" % [chapter.size, chapter.size, chapter_index + 1])
				quit(1)
				return
			var line := PuzzleCodec.encode(puzzle)
			if not _verified(line):
				push_error("Generated puzzle failed verification: %s" % line)
				quit(1)
				return
			lines.append(line)
			print("chapter %d level %d: %dx%d k%d band %d score %d  (%.1f s)" % [chapter_index + 1 + kept.size() / SLOTS.size(), slot + 1, puzzle.size, puzzle.size, puzzle.k, puzzle.band, puzzle.score, (Time.get_ticks_msec() - started) / 1000.0])
	var file := FileAccess.open(out, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % out)
		quit(1)
		return
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("Wrote %d puzzles to %s in %.1f s" % [lines.size() - 1, out, (Time.get_ticks_msec() - started) / 1000.0])
	quit(0)


func _build_daily(count: int) -> void:
	var started := Time.get_ticks_msec()
	var grader := DifficultyGrader.new(HumanSolver.standard())
	var generator := PuzzleGenerator.new(SeededRandom.new(DAILY_SEED), grader)
	var lines := PackedStringArray(["# Daily pool, one puzzle per day (day %% %d). Generated by tools/generate_bank.gd (seed %d). Do not edit by hand." % [count, DAILY_SEED]])
	for i in count:
		var size: int = DAILY_SIZES[i % 7]
		var puzzle := _make(generator, size, 2, 3)
		var line := PuzzleCodec.encode(puzzle) if puzzle != null else ""
		if puzzle == null or not _verified(line):
			push_error("Could not make daily puzzle %d (%dx%d)" % [i, size, size])
			quit(1)
			return
		lines.append(line)
		if i % 7 == 6:
			print("daily %d / %d  (%.1f s)" % [i + 1, count, (Time.get_ticks_msec() - started) / 1000.0])
	var file := FileAccess.open(DAILY_OUT, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % DAILY_OUT)
		quit(1)
		return
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("Wrote %d daily puzzles in %.1f s" % [count, (Time.get_ticks_msec() - started) / 1000.0])
	quit(0)


## Tries the wanted band first, then any band the chapter allows (a few
## rounds: big grids often fail to become unique), and only then one band
## harder, so a chapter is never left short.
func _make(generator: PuzzleGenerator, size: int, band: int, cap: int, k := 1, mask := PackedByteArray()) -> Puzzle:
	var puzzle := generator.generate(size, band, band, 30, k, mask)
	for _round in 4:
		if puzzle != null:
			return puzzle
		puzzle = generator.generate(size, 1, cap, 60, k, mask)
	if puzzle == null:
		puzzle = generator.generate(size, 1, mini(cap + 1, 4), 120, k, mask)
	return puzzle


func _build_shapes() -> void:
	var started := Time.get_ticks_msec()
	var shapes := BoardShape.list_from(Catalog.read_json("res://data/shapes.json"))
	var generator := PuzzleGenerator.new(SeededRandom.new(SHAPES_SEED), DifficultyGrader.new(HumanSolver.standard()))
	var lines := PackedStringArray(["# Weekend Garden: %d weekends x %d shaped puzzles, shapes in data/shapes.json order in turn. Generated by tools/generate_bank.gd (seed %d). Do not edit by hand." % [WEEKENDS, SHAPE_BANDS.size(), SHAPES_SEED]])
	for weekend in WEEKENDS:
		var shape: BoardShape = shapes[weekend % shapes.size()]
		for band: int in SHAPE_BANDS:
			var puzzle := _make(generator, shape.size, band, band, 1, shape.mask)
			var line := PuzzleCodec.encode(puzzle) if puzzle != null else ""
			if puzzle == null or not _verified(line):
				push_error("Could not make a %s puzzle (band %d)" % [shape.id, band])
				quit(1)
				return
			lines.append(line)
		print("weekend %d (%s)  (%.1f s)" % [weekend + 1, shape.id, (Time.get_ticks_msec() - started) / 1000.0])
	var file := FileAccess.open(SHAPES_OUT, FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % SHAPES_OUT)
		quit(1)
		return
	file.store_string("\n".join(lines) + "\n")
	file.close()
	print("Wrote %d shaped puzzles to %s in %.1f s" % [lines.size() - 1, SHAPES_OUT, (Time.get_ticks_msec() - started) / 1000.0])
	quit(0)


func _verified(line: String) -> bool:
	var decoded := PuzzleCodec.decode(line)
	return decoded != null and SolutionCounter.count(decoded, 2) == 1
