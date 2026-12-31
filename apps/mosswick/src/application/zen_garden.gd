class_name ZenGarden
extends RefCounted
## Zen Garden: endless fresh puzzles grown on the phone, for when the
## districts are done or the mind wants calm. No clock pressure, no acorns
## (so nothing to farm), just the puzzle. `grow` is slow (up to a second or
## two), so callers run it on a worker thread; one grow runs at a time.

const SIZES := [6, 7, 8]
const BAND_NAMES := ["", "Easy", "Medium", "Hard"]
const ATTEMPTS := 16
## The bands each choice accepts, first exactly, then a neighbour.
const BANDS := {1: [[1, 1], [1, 2]], 2: [[2, 2], [1, 3]], 3: [[3, 4], [2, 4]]}

var _random: RandomProvider


func _init(random: RandomProvider) -> void:
	_random = random


## True while a grow runs (on a worker thread). One at a time: the garden's
## random source is shared and a second grow would only queue behind it.
var growing: bool:
	get:
		_lock.lock()
		var busy := _growing
		_lock.unlock()
		return busy
var _growing := false
var _lock := Mutex.new()


## A new unique puzzle near the asked size and band, or null if none grew
## (or one is already growing). Safe to call from a worker thread.
func grow(size: int, band: int) -> Puzzle:
	_lock.lock()
	if _growing:
		_lock.unlock()
		return null
	_growing = true
	_lock.unlock()
	var puzzle := _grow(size, band)
	_lock.lock()
	_growing = false
	_lock.unlock()
	return puzzle


func _grow(size: int, band: int) -> Puzzle:
	size = clampi(size, SIZES[0], SIZES[-1])
	band = clampi(band, 1, 3)
	var generator := PuzzleGenerator.new(_random, DifficultyGrader.new(HumanSolver.standard()))
	for range_of: Array in BANDS[band]:
		var puzzle := generator.generate(size, range_of[0], range_of[1], ATTEMPTS)
		if puzzle != null:
			return puzzle
	return generator.generate(size, 1, 4, ATTEMPTS)
