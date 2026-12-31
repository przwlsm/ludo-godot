class_name PuzzleMode
extends RefCounted
## One way to play a puzzle: which puzzle it is, what the Puzzle screen says
## about it, where Back goes, what a solve records and the result it shows.
## The screen asks its mode and never checks which one it has, so a new way to
## play is a new subclass and a line in PuzzleModes. This base pays nothing
## and records nothing.

const BAND_NAMES := ["", "Easy", "Medium", "Hard", "Expert"]

## The puzzle to play, or null when it could not be loaded.
var puzzle: Puzzle


func title() -> String:
	return ""


## The line under the title ("" when the puzzle could not be loaded).
func subtitle() -> String:
	if puzzle == null:
		return ""
	var grid := "%d×%d · %s" % [puzzle.size, puzzle.size, BAND_NAMES[clampi(puzzle.band, 0, 4)]]
	if puzzle.k > 1:
		grid += " · %d each" % puzzle.k
	return _describe(grid)


## The district whose outfit the pieces wear.
func district_id() -> String:
	return "village"


## Cells that start as stepping stones.
func stones() -> PackedInt32Array:
	return PackedInt32Array()


## The first line under the board, or "" for the usual how-to-tap line.
func opening() -> String:
	return ""


## Back: goes to the screen this puzzle was opened from.
func leave() -> void:
	App.router.go(App.VILLAGE)


## The puzzle was just solved, in `seconds`: record it and pay it.
func record(_perfect: bool, _seconds: int) -> void:
	pass


## The result to show once the board has celebrated (after record()).
func result() -> Control:
	return null


## The subtitle, given the puzzle's size and difficulty in words.
func _describe(grid: String) -> String:
	return grid


## Shares a time to beat. Returns what to tell the player.
static func _share(pool: String, level: int, seconds: int, place: String) -> String:
	return ShareCopy.send(ShareCopy.challenge(Challenge.new(pool, level, seconds, App.invites.my_code()), place))


## The outfit district of a pool: its own, or the Village's.
static func _district_of(pool: String) -> String:
	var district := App.district_of_pool(pool)
	return district.id if district != null else "village"


static func _place_of(pool: String) -> String:
	var district := App.district_of_pool(pool)
	return district.name if district != null else "Mosswick Village"
