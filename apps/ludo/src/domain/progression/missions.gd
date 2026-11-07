class_name Missions
## Daily missions (spec section 7, server todays_missions / bump_mission /
## claim_mission): three a day from the pool, picked per player and date the
## way the server does it (the pool ordered by md5(uid + date + id)), so a
## player sees the same three on every device. Events from matches and the
## wheel fill them; each pays coins, gems and XP once when claimed.

const PER_DAY := 3

## Events that fill missions.
const GAME := "game"
const WIN_ONLINE := "win_online"
const ONLINE := "online"
const WIN_BOT := "win_bot"
const SIX := "six"
const CAPTURE := "capture"
const HOME := "home"
const SPIN := "spin"

const POOL := [
	{"id": "play-3", "title": "Play 3 games", "event": GAME, "target": 3, "coins": 150, "xp": 40, "gems": 0},
	{"id": "win-online-1", "title": "Win an online match", "event": WIN_ONLINE, "target": 1, "coins": 300, "xp": 60, "gems": 2},
	{"id": "online-2", "title": "Finish 2 online matches", "event": ONLINE, "target": 2, "coins": 200, "xp": 50, "gems": 0},
	{"id": "beat-bot-2", "title": "Beat the computer twice", "event": WIN_BOT, "target": 2, "coins": 120, "xp": 40, "gems": 0},
	{"id": "sixes-5", "title": "Roll five sixes", "event": SIX, "target": 5, "coins": 100, "xp": 30, "gems": 0},
	{"id": "capture-3", "title": "Capture 3 coins", "event": CAPTURE, "target": 3, "coins": 150, "xp": 40, "gems": 0},
	{"id": "home-4", "title": "Bring 4 coins home", "event": HOME, "target": 4, "coins": 120, "xp": 30, "gems": 0},
	{"id": "spin-1", "title": "Spin the lucky wheel", "event": SPIN, "target": 1, "coins": 50, "xp": 20, "gems": 0},
]


## The player's three missions for a day.
static func for_day(uid: String, day: int) -> Array:
	var date := UtcDay.date_string(day)
	var ordered := POOL.duplicate()
	ordered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (uid + date + a.id).md5_text() < (uid + date + b.id).md5_text())
	return ordered.slice(0, PER_DAY)


static func mission(uid: String, day: int, id: String) -> Dictionary:
	for m: Dictionary in for_day(uid, day):
		if m.id == id:
			return m
	return {}


## Moves the profile's missions to `day`, clearing yesterday's.
static func start_day(profile: Profile, day: int) -> Profile:
	if profile.missions_day == day:
		return profile
	var next := profile.copy()
	next.missions_day = day
	next.mission_progress = {}
	next.missions_claimed.clear()
	return next


## Adds events ({event: amount}) to today's missions.
static func record(profile: Profile, day: int, events: Dictionary) -> Profile:
	var next := start_day(profile, day).copy()
	for m: Dictionary in for_day(profile.uid, day):
		var amount: int = events.get(m.event, 0)
		if amount > 0:
			next.mission_progress[m.id] = mini(m.target, next.mission_progress.get(m.id, 0) + amount)
	return next


static func progress(profile: Profile, day: int, id: String) -> int:
	return profile.mission_progress.get(id, 0) if profile.missions_day == day else 0


static func claimed(profile: Profile, day: int, id: String) -> bool:
	return profile.missions_day == day and profile.missions_claimed.has(id)


static func can_claim(profile: Profile, day: int, id: String) -> bool:
	var m := mission(profile.uid, day, id)
	return not m.is_empty() and not claimed(profile, day, id) and progress(profile, day, id) >= m.target


static func claim(profile: Profile, day: int, id: String) -> Profile:
	if not can_claim(profile, day, id):
		return null
	var m := mission(profile.uid, day, id)
	var next := profile.copy()
	next.coins += m.coins
	next.gems += m.gems
	next = Progression.grant_xp(next, m.xp)
	next.missions_claimed.append(id)
	return next
