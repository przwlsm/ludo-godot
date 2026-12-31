class_name PaidMode
extends PuzzleMode
## A puzzle that pays acorns: a district level, the daily or a Weekend Garden
## shape. Subclasses complete it and build the panel; this adds what every
## paid solve has: badges, the building it cleared, sharing and ad offers.

## Acorns Barnaby just gave for the tutorial (0: none), told in the opening.
var welcome_gift := 0

var _report: SolveReport
var _perfect := false
var _seconds := 0
## The building this solve restored (its chapter's last puzzle), or null.
var _restored: Building


func opening() -> String:
	return "Barnaby's welcome gift: %d acorns for the village!" % welcome_gift if welcome_gift > 0 else ""


func record(perfect: bool, seconds: int) -> void:
	_perfect = perfect
	_seconds = seconds
	var before := App.restoration.restored_count()
	_report = _complete()
	App.note_solve(seconds, puzzle, _is_daily())
	_restored = App.restoration.buildings[before] if App.restoration.restored_count() > before else null


func result() -> Control:
	var panel := _panel()
	panel.home_pressed.connect(func() -> void: App.router.go(App.VILLAGE))
	panel.share_pressed.connect(func() -> void: panel.say(_send_challenge()))
	SolveOffers.add_to(panel, _report, _village_goal())
	return panel


## Completes the puzzle where it belongs and returns what it paid.
func _complete() -> SolveReport:
	return SolveReport.new(0, 0, false)


## The result panel, with its Next button connected.
func _panel() -> SolvedPanel:
	return SolvedPanel.new(_report, _perfect, "", subtitle(), "")


## Shares this puzzle and the time to beat. Returns what to tell the player.
func _send_challenge() -> String:
	return ""


func _is_daily() -> bool:
	return false


## The building this solve worked on: the one it just restored, or the one
## whose moss the Village puzzles are clearing now.
func _village_goal() -> Dictionary:
	if _restored != null:
		return {"name": _restored.name, "solved": Restoration.PUZZLES_EACH, "needed": Restoration.PUZZLES_EACH, "restored": true}
	return App.restoration.goal()
