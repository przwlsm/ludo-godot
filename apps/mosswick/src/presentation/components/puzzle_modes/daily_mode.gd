class_name DailyMode
extends PaidMode
## Today's daily puzzle: keeps the streak and joins the friends' times.

var _day: int


func _init() -> void:
	_day = App.daily.today()
	puzzle = App.daily.puzzle_for(_day)


func title() -> String:
	return "Daily puzzle"


func leave() -> void:
	App.router.go(App.DAILY)


func record(perfect: bool, seconds: int) -> void:
	super(perfect, seconds)
	App.daily_friends.post(_day, seconds)


func _describe(grid: String) -> String:
	var date := DailyPuzzles.date_of(_day)
	return "%s %d · %s" % [ShareCopy.MONTHS[date.month - 1], date.day, grid]


func _complete() -> SolveReport:
	return App.daily.complete(_day, _perfect)


func _is_daily() -> bool:
	return true


func _send_challenge() -> String:
	return _share(Challenge.DAILY, _day, _seconds, "")


func _panel() -> SolvedPanel:
	var note := subtitle()
	if _report.streak_lamps > 0:
		note = "%d-day streak! +%d hint lamp%s" % [_report.streak_days, _report.streak_lamps, "" if _report.streak_lamps == 1 else "s"]
		UiFeedback.win()
	var panel := SolvedPanel.new(_report, _perfect, "Daily cleared!", note, "CALENDAR")
	panel.next_pressed.connect(func() -> void: App.router.go(App.DAILY))
	return panel
