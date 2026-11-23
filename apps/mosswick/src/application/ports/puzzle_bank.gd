class_name PuzzleBank
extends RefCounted
## Port: the shipped puzzles, by pool ("village", "daily", ...) and level.


func level_count(_pool: String) -> int:
	return 0


## The puzzle, or null when the pool or level doesn't exist.
func puzzle(_pool: String, _level: int) -> Puzzle:
	return null
