class_name Stones
extends RefCounted
## Lantern Garden's stepping stones: a few tiles of each puzzle hold a stone,
## and no piece can sit on a stone. They are fixed leaves the player can't
## change, chosen only among tiles that are empty in the solution, so every
## puzzle stays solvable and keeps its one answer. The choice is worked out
## from the level, so everyone sees the same stones.


## The stone tiles for `puzzle`; the same `seed_value` always gives the same.
static func pick(puzzle: Puzzle, seed_value: int) -> PackedInt32Array:
	var free := PackedInt32Array()
	for cell in puzzle.cell_count():
		if puzzle.is_on(cell) and not puzzle.is_solution_cell(cell):
			free.append(cell)
	var count := mini(clampi(puzzle.size / 2, 2, 6), free.size())
	var state := absi(seed_value) % 2147483647 + 1
	var stones := PackedInt32Array()
	for i in count:
		# A small fixed-step shuffle (Park-Miller): looks, not luck in play.
		state = (state * 48271) % 2147483647
		var at := i + state % (free.size() - i)
		var picked := free[at]
		free[at] = free[i]
		free[i] = picked
		stones.append(picked)
	stones.sort()
	return stones


## A seed for a pool's level, stable across versions and phones.
static func seed_of(pool: String, level: int) -> int:
	var value := 5381
	for i in pool.length():
		value = (value * 33 + pool.unicode_at(i)) % 2147483647
	return (value + level * 7919) % 2147483647
