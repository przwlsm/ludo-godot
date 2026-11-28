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


func puzzle(level: int) -> Puzzle:
	return _bank.puzzle(pool, level)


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
	report.seconds = maxi(0, seconds)
	report.par = target
	report.best_before = best_before
	report.new_best = best_before > 0 and seconds > 0 and seconds < best_before
	if report.total() > 0:
		_wallet.earn_acorns(report.total())
	GiftBox.count_into(gift_box, report)
	return report
