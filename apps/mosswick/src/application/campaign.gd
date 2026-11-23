class_name Campaign
extends RefCounted
## The level flow of one district pool: which level is next, and what a solve
## pays (spec §5, §7). Levels come in chapters of 10.

const CHAPTER := 10

var pool: String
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


## Records a solve and pays it. Replays pay nothing, so a level can't be farmed.
func complete(level: int, perfect: bool) -> SolveReport:
	var puzzle_solved := puzzle(level)
	if puzzle_solved == null:
		return SolveReport.new(0, 0, false)
	var first := _progress.record(pool, level, perfect)
	if not first:
		return SolveReport.new(0, 0, false)
	var acorns := _economy.solve_reward(puzzle_solved.band, perfect)
	var chapter_bonus := 0
	if (level + 1) % CHAPTER == 0 or is_last(level):
		chapter_bonus = _economy.chapter_complete
	_wallet.earn_acorns(acorns + chapter_bonus)
	return SolveReport.new(acorns, chapter_bonus, true)
