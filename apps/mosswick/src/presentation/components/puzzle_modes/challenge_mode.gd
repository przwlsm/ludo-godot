class_name ChallengeMode
extends PuzzleMode
## A friend's challenge: any level or daily, for the race alone. It pays no
## acorns and records no progress.

var _challenge: Challenge
var _seconds := 0


## `challenge` must name a puzzle that exists (App.challenge_puzzle).
func _init(challenge: Challenge) -> void:
	_challenge = challenge
	puzzle = App.challenge_puzzle(challenge)


func title() -> String:
	return "Challenge"


func district_id() -> String:
	return super() if _challenge.is_daily() else _district_of(_challenge.pool)


func stones() -> PackedInt32Array:
	return super() if _challenge.is_daily() else App.stones_for(_challenge.pool, _challenge.level)


func opening() -> String:
	return "Your friend solved this in %s. Can you beat it?" % Challenge.time_text(_challenge.seconds)


func leave() -> void:
	App.router.go(App.FRIENDS)


func record(_perfect: bool, seconds: int) -> void:
	_seconds = seconds


func result() -> Control:
	if _seconds <= _challenge.seconds:
		App.achievements.bump("challenge_wins")
	var panel := ChallengePanel.new(_seconds, _challenge.seconds)
	panel.home_pressed.connect(func() -> void: App.router.go(App.VILLAGE))
	panel.share_pressed.connect(func() -> void:
		panel.say(_share(_challenge.pool, _challenge.level, _seconds, _place_of(_challenge.pool))))
	return panel


func _describe(grid: String) -> String:
	return "Beat %s · %s" % [Challenge.time_text(_challenge.seconds), grid]
