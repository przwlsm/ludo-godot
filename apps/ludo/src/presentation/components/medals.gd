class_name Medals
## The milestone medals shown in the Collection Room and on the Cups screen:
## earned by playing, never bought.

## [id, name, what it takes, stat, target].
const MEDALS := [
	["first", "First Roll", "Play your first match", "games", 1],
	["regular", "Regular", "Play 25 matches", "games", 25],
	["veteran", "Veteran", "Play 100 matches", "games", 100],
	["winner", "Winner", "Win a match", "wins", 1],
	["champion", "Champion", "Win 25 matches", "wins", 25],
	["streak", "Hot Hand", "Win 3 in a row", "best_streak", 3],
	["unstoppable", "Unstoppable", "Win 7 in a row", "best_streak", 7],
	["throne", "Crowned", "Win a cup", "thrones", 1],
]


## The player's count for a medal's stat.
static func value(profile: Profile, stat: String) -> int:
	return profile.thrones.size() if stat == "thrones" else int(profile.get(stat))


## How many medals the player has earned.
static func earned(profile: Profile) -> int:
	var count := 0
	for medal: Array in MEDALS:
		if value(profile, medal[3]) >= medal[4]:
			count += 1
	return count
