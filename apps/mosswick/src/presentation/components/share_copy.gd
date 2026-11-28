class_name ShareCopy
extends RefCounted
## The messages players send to friends, and the share itself: the phone's
## share sheet, else the clipboard. Every message ends with the Play link.

const MONTHS := ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]


## An invite: the code and what it's worth to both players.
static func invite(code: String) -> String:
	var rules := App.invites.rules()
	return "Come solve cosy logic puzzles with me in Mosswick! Use my invite code %s: solve %d levels and we both get %d hint lamps.\n%s" % [code, rules.solves_needed, rules.friend_lamps, App.store_link(code)]


## A challenge: the level, the time to beat, and the code that opens it.
static func challenge(challenge: Challenge, place: String) -> String:
	var where := "level %d of %s" % [challenge.level + 1, place]
	if challenge.is_daily():
		var date := DailyPuzzles.date_of(challenge.level)
		where = "the daily puzzle of %s %d" % [MONTHS[clampi(date.month - 1, 0, 11)], date.day]
	return "I solved %s in Mosswick in %s. Can you beat me? Open Mosswick, tap Friends and enter %s\n%s" % [where, Challenge.time_text(challenge.seconds), challenge.code(), App.store_link(challenge.inviter)]


## Shares `text`. Returns what to tell the player ("" when the sheet opened).
static func send(text: String) -> String:
	UiFeedback.tap()
	return "" if ShareSheet.share(text, "Share Mosswick") else "Copied! Paste it into a message to a friend."
