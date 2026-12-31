class_name WeekendMode
extends PaidMode
## A Weekend Garden puzzle: a shaped board from this weekend's three.

var _level: int
var _campaign: Campaign


## Only this weekend's puzzles; anything else opens the first unsolved.
func _init(level: int) -> void:
	var allowed := App.weekend.levels()
	_level = level if allowed.has(level) else maxi(App.weekend.next_level(), allowed[0])
	_campaign = App.campaign_for(WeekendEvent.POOL)
	puzzle = _campaign.puzzle(_level)


func title() -> String:
	return "Weekend Garden"


func _describe(grid: String) -> String:
	var shape := App.weekend.shape()
	return "%s · %d of %d · %s" % [shape.name if shape != null else "Shaped", App.weekend.levels().find(_level) + 1, WeekendEvent.PER_WEEKEND, grid]


func _complete() -> SolveReport:
	var report := _campaign.complete(_level, _perfect, _seconds)
	App.weekend.note_solved(_level)
	return report


func _panel() -> SolvedPanel:
	var next_level := App.weekend.next_level()
	var panel := SolvedPanel.new(_report, _perfect, "Weekend puzzle solved!", subtitle(), "NEXT SHAPE" if next_level >= 0 else "BONUS")
	panel.hide_share()  # shapes have no challenge code
	panel.next_pressed.connect(func() -> void:
		if next_level >= 0:
			App.router.go(App.PUZZLE, {"weekend": true, "level": next_level})
		else:
			App.router.go(App.VILLAGE))
	return panel
