class_name DailyReminder
extends RefCounted
## The one gentle reminder a day (spec §0 calm: never more): in the evening,
## the daily puzzle is ready, or the streak is waiting. Off when the player
## turns it off in Settings; nothing at all when the phone can't notify.

const ID := "daily"
const HOUR := 19
const MINUTE := 0

var _reminders: Reminders
var _preferences: Preferences
var _daily: DailyPuzzles


func _init(reminders: Reminders, preferences: Preferences, daily: DailyPuzzles) -> void:
	_reminders = reminders
	_preferences = preferences
	_daily = daily


func available() -> bool:
	return _reminders.available()


## Sets tomorrow's words (after a solve, a setting change, a start).
func refresh() -> void:
	if not _reminders.available():
		return
	if not _preferences.flag("reminders"):
		_reminders.cancel(ID)
		return
	var text := message(_daily.streak())
	_reminders.schedule_daily(ID, HOUR, MINUTE, text[0], text[1])


## [title, body] for a streak of `streak` days.
static func message(streak: int) -> PackedStringArray:
	if streak >= 2:
		return PackedStringArray(["Your %d-day streak" % streak, "Today's daily puzzle is ready. Keep the streak growing!"])
	return PackedStringArray(["Today's puzzle is ready", "A fresh daily puzzle is waiting in Mosswick."])
