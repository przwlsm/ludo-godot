class_name ZenMode
extends PuzzleMode
## A Zen Garden puzzle, grown on the phone. It pays nothing.

var _band: int
var _perfect := false
var _seconds := 0


## `band`: the difficulty asked for, to grow another like it.
func _init(grown: Puzzle, band: int) -> void:
	puzzle = grown
	_band = clampi(band, 1, 3)


func title() -> String:
	return "Zen Garden"


func opening() -> String:
	return "A fresh puzzle, grown just now. No clock, no rush."


func leave() -> void:
	App.router.go(App.ZEN)


func record(perfect: bool, seconds: int) -> void:
	_perfect = perfect
	_seconds = seconds
	App.achievements.bump("zen")


func result() -> Control:
	var panel := SolvedPanel.new(SolveReport.new(0, 0, false), _perfect, "Zen puzzle solved!", subtitle(), "ANOTHER")
	panel.calm()
	panel.say("Solved in %s. Breathe, then grow another." % Challenge.time_text(_seconds))
	panel.next_pressed.connect(func() -> void: App.router.go(App.ZEN, {"auto": true, "size": puzzle.size, "band": _band}))
	panel.home_pressed.connect(func() -> void: App.router.go(App.VILLAGE))
	return panel
