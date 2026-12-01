class_name Campaign
extends RefCounted
## The level flow of one district pool: which level is next, and what a solve
## pays (spec §5, §7). Levels come in chapters of 10.

const CHAPTER := 10

var pool: String
## Counts new solves towards the mystery gift (optional).
var gift_box: GiftBox
var _bank: PuzzleBank
var _progress: Progress
var _wallet: Wallet
var _economy: EconomyRules


func _init(p_pool: String, bank: PuzzleBank, progress: Progress, wallet: Wallet, economy: EconomyRules) -> void:
	pool = p_pool
	_bank = bank
	_progress = progress
	_wallet = wallet
	_economy = economy


func level_count() -> int:
	return _bank.level_count(pool)


func current_level() -> int:
	return _progress.next_level(pool, level_count())


## The level as this journey shows it (turned or mirrored on later journeys).
func puzzle(level: int) -> Puzzle:
	var found := _bank.puzzle(pool, level)
	var turn := int(journey_turn.call()) if journey_turn.is_valid() else 0
	return found.transformed(turn) if found != null and turn != 0 else found


func chapter_of(level: int) -> int:
	return level / CHAPTER + 1


func is_last(level: int) -> bool:
	return level >= level_count() - 1


## The target time for a level's time star (0 when the level doesn't exist).
func par(level: int) -> int:
	var found := puzzle(level)
	return _economy.par_seconds(found.size, found.band, found.k) if found != null else 0


## Records a solve and pays it, with its stars. A replay pays only for stars
## it earns for the first time, so a level can't be farmed. `seconds` is how
## long the solve took (0 when not kept: no time star).
## The restored village's perks (set by the composition root), or null.
var perks: VillagePerks
## How this journey turns the boards: Callable() -> 0..7 (Puzzle.transformed),
## set for the areas; unset, levels look as made.
var journey_turn := Callable()
## Lamps for the first time every level of this area is solved (0 for pools
## that aren't areas, like the Weekend Garden), and the area's name.
var area_lamps := 0
var area_name := ""


func complete(level: int, perfect: bool, seconds := 0) -> SolveReport:
	var puzzle_solved := puzzle(level)
	if puzzle_solved == null:
		return SolveReport.new(0, 0, false)
	var target := par(level)
	var stars := _economy.stars_for(perfect, seconds, target)
	var before := _progress.stars(pool, level)
	var best_before := _progress.record_time(pool, level, seconds)
	var first := _progress.record(pool, level, perfect, stars)
	var report: SolveReport
	if first:
		var acorns := _economy.solve_reward(puzzle_solved.band, perfect)
		var chapter_bonus := 0
		if (level + 1) % CHAPTER == 0 or is_last(level):
			chapter_bonus = _economy.chapter_complete
		report = SolveReport.new(acorns, chapter_bonus, true)
	else:
		report = SolveReport.new(0, 0, false)
		report.star_bonus = maxi(0, stars - before) * _economy.star_bonus
	report.stars = stars
	report.stars_before = before
	report.perfect = perfect
	_add_perks(report, maxi(0, stars - before))
	if first and _progress.solved_count(pool) == level_count():
		# The whole area is done, this very solve: once, never on a replay.
		report.area_done = area_name
		report.area_lamps = area_lamps
		if area_lamps > 0:
			_wallet.earn_lamps(area_lamps)
	report.seconds = maxi(0, seconds)
	report.par = target
	report.best_before = best_before
	report.new_best = best_before > 0 and seconds > 0 and seconds < best_before
	if report.total() > 0:
		_wallet.earn_acorns(report.total())
	GiftBox.count_into(gift_box, report)
	return report


## The village's perks on a solve: a share more of the acorns it paid, and
## acorns for each star newly earned.
func _add_perks(report: SolveReport, new_stars: int) -> void:
	if perks == null:
		return
	var names: PackedStringArray = []
	var percent := perks.amount("acorn_bonus")
	var paid := report.acorns + report.chapter_bonus + report.star_bonus
	if percent > 0 and paid > 0:
		report.perk_bonus += maxi(1, roundi(paid * percent / 100.0))
		names.append("Wishing well")
	var per_star := perks.amount("star_bonus")
	if per_star > 0 and new_stars > 0:
		report.perk_bonus += per_star * new_stars
		names.append("Star gazing")
	var perfect := perks.amount("perfect_bonus")
	if perfect > 0 and report.first_time and report.perfect:
		report.perk_bonus += perfect
		names.append("Lantern light")
	report.perk_name = " + ".join(names)
