class_name DailyGift
## The 7-day gift calendar (spec section 7, server claim_daily_gift): one claim
## per UTC day; consecutive days climb the calendar, a missed day starts it again.
## Day 7 adds gems, and Ludo Club members get gems every day.

const CALENDAR := [100, 150, 200, 300, 400, 500, 750]
const DAY_SEVEN_GEMS := 25
const CLUB_GEMS := 10


static func available(profile: Profile, day: int) -> bool:
	return day > profile.gift_day


## The streak a claim on `day` would reach.
static func streak_on(profile: Profile, day: int) -> int:
	return profile.gift_streak + 1 if profile.gift_day == day - 1 else 1


## The calendar day (1 to 7) a claim on `day` would pay.
static func calendar_day(profile: Profile, day: int) -> int:
	return (streak_on(profile, day) - 1) % CALENDAR.size() + 1


## {coins, gems} for calendar day `n` (1 to 7).
static func reward(n: int, club := false) -> Dictionary:
	return {
		"coins": CALENDAR[clampi(n, 1, CALENDAR.size()) - 1],
		"gems": (DAY_SEVEN_GEMS if n == CALENDAR.size() else 0) + (CLUB_GEMS if club else 0),
	}


static func claim(profile: Profile, day: int) -> Profile:
	if not available(profile, day):
		return null
	var streak := streak_on(profile, day)
	var paid := reward((streak - 1) % CALENDAR.size() + 1, profile.is_club(day))
	var next := profile.copy()
	next.coins += paid.coins
	next.gems += paid.gems
	next.gift_day = day
	next.gift_streak = streak
	return next
