class_name Missions
## Daily missions: three a day from a pool, each counting something done in
## matches against the computer, each paying coins and Royal Pass XP once done.
## The day's three come from a hash of the day, so they are the same all day.

const PER_DAY := 3

const POOL := [
	{"id": "win2", "title": "Win 2 matches", "stat": "wins", "target": 2, "coins": 300, "xp": 60},
	{"id": "play3", "title": "Play 3 matches", "stat": "games", "target": 3, "coins": 200, "xp": 50},
	{"id": "sixes5", "title": "Roll 5 sixes", "stat": "sixes", "target": 5, "coins": 150, "xp": 40},
	{"id": "capture3", "title": "Capture 3 coins", "stat": "captures", "target": 3, "coins": 250, "xp": 50},
	{"id": "home4", "title": "Bring 4 coins home", "stat": "coins_home", "target": 4, "coins": 200, "xp": 50},
	{"id": "capture6", "title": "Capture 6 coins", "stat": "captures", "target": 6, "coins": 400, "xp": 80},
	{"id": "bigwin", "title": "Win at a table of 5 or more", "stat": "big_wins", "target": 1, "coins": 450, "xp": 90},
	{"id": "quickwin", "title": "Win a Quick game", "stat": "quick_wins", "target": 1, "coins": 250, "xp": 50},
]


## The three missions for a day.
static func for_day(day: int) -> Array:
	var first := absi(day * 2654435761) % POOL.size()
	var out := []
	for i in PER_DAY:
		# Stepping by 3 (coprime with the pool's 8) keeps the three distinct.
		out.append(POOL[(first + i * 3) % POOL.size()])
	return out


## What a finished match counts towards missions.
static func match_counts(won: bool, stats: MatchStats, players: int, variant: String) -> Dictionary:
	return {
		"games": 1,
		"wins": 1 if won else 0,
		"sixes": stats.sixes,
		"captures": stats.captures,
		"coins_home": stats.coins_home,
		"big_wins": 1 if won and players > 4 else 0,
		"quick_wins": 1 if won and (variant == GameVariant.QUICK1 or variant == GameVariant.QUICK2) else 0,
	}


## Moves the profile's missions to `day`, clearing yesterday's.
static func start_day(profile: Profile, day: int) -> Profile:
	if profile.missions_day == day:
		return profile
	var next := profile.copy()
	next.missions_day = day
	next.mission_progress = {}
	next.missions_claimed.clear()
	return next


static func record(profile: Profile, day: int, counts: Dictionary) -> Profile:
	var next := start_day(profile, day).copy()
	for mission: Dictionary in for_day(day):
		var done: int = next.mission_progress.get(mission.id, 0)
		next.mission_progress[mission.id] = mini(mission.target, done + counts.get(mission.stat, 0))
	return next


static func progress(profile: Profile, day: int, id: String) -> int:
	return profile.mission_progress.get(id, 0) if profile.missions_day == day else 0


static func claimed(profile: Profile, day: int, id: String) -> bool:
	return profile.missions_day == day and profile.missions_claimed.has(id)


static func can_claim(profile: Profile, day: int, id: String) -> bool:
	for mission: Dictionary in for_day(day):
		if mission.id == id:
			return not claimed(profile, day, id) and progress(profile, day, id) >= mission.target
	return false


static func claim(profile: Profile, day: int, id: String) -> Profile:
	if not can_claim(profile, day, id):
		return null
	var mission: Dictionary = {}
	for m: Dictionary in for_day(day):
		if m.id == id:
			mission = m
	var next := Progression.grant(Progression.grant(profile, Reward.coins(mission.coins)), Reward.xp(mission.xp))
	next.missions_claimed.append(id)
	return next
