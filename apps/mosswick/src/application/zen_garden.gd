class_name ZenGarden
extends RefCounted
## Zen Garden: endless fresh puzzles grown on the phone, for when the
## districts are done or the mind wants calm. No clock pressure, no acorns
## (so nothing to farm), just the puzzle. `grow` is slow (up to a second or
## two) and touches no shared state, so callers run it on a worker thread.

const SIZES := [6, 7, 8]
const BAND_NAMES := ["", "Easy", "Medium", "Hard"]
const ATTEMPTS := 16
## The bands each choice accepts, first exactly, then a neighbour.
const BANDS := {1: [[1, 1], [1, 2]], 2: [[2, 2], [1, 3]], 3: [[3, 4], [2, 4]]}

var _random: RandomProvider


func _init(random: RandomProvider) -> void:
	_random = random


## A new unique puzzle near the asked size and band, or null if none grew.
func grow(size: int, band: int) -> Puzzle:
	size = clampi(size, SIZES[0], SIZES[-1])
	band = clampi(band, 1, 3)
	var generator := PuzzleGenerator.new(_random, DifficultyGrader.new(HumanSolver.standard()))
	for range_of: Array in BANDS[band]:
		var puzzle := generator.generate(size, range_of[0], range_of[1], ATTEMPTS)
		if puzzle != null:
			return puzzle
	return generator.generate(size, 1, 4, ATTEMPTS)
