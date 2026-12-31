class_name PuzzleModes
## Picks the PuzzleMode for the params the Puzzle screen was opened with.
## Params are checked here; anything that can't be played falls back to the
## next open level.


static func from_params(params: Dictionary) -> PuzzleMode:
	var zen: Variant = params.get("zen")
	if zen is Puzzle:
		return ZenMode.new(zen, int(params.get("band", zen.band)))
	var challenge: Variant = params.get("challenge")
	if challenge is Challenge and App.challenge_puzzle(challenge) != null:
		return ChallengeMode.new(challenge)
	var mode := _paid(params)
	var gift: Variant = params.get("gift", 0)
	mode.welcome_gift = gift if gift is int else 0
	return mode


static func _paid(params: Dictionary) -> PaidMode:
	if params.get("daily") == true:
		return DailyMode.new()
	var asked: Variant = params.get("level", -1)
	var level: int = asked if asked is int else -1
	if params.get("weekend") == true and App.weekend.has_puzzles():
		return WeekendMode.new(level)
	var pool: Variant = params.get("pool", App.POOL)
	return LevelMode.new(pool if pool is String else App.POOL, level)
