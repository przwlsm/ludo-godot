class_name AdRewards
## What a watched rewarded ad pays, with daily caps (spec section 7, server
## claim_ad_reward). A spin credit pays nothing now; LuckySpin uses it instead
## of gems. The rescue boost needs today's rescue first. "Double it" is settled
## with an online match, so it only has a cap here.

const COIN := "coin"
const GEM := "gem"
const SPIN := "spin"
const RESCUE_BOOST := "rescue-boost"
const DOUBLE_UP := "double-up"

const CAPS := {COIN: 4, GEM: 5, SPIN: 3, RESCUE_BOOST: 1, DOUBLE_UP: 3}
const COIN_AMOUNT := 500
const GEM_AMOUNT := 1
const RESCUE_BOOST_AMOUNT := 500


static func used(profile: Profile, day: int, kind: String) -> int:
	return profile.count_on(day, "ad:" + kind)


static func can_claim(profile: Profile, day: int, kind: String) -> bool:
	if not CAPS.has(kind) or used(profile, day, kind) >= CAPS[kind]:
		return false
	return kind != RESCUE_BOOST or profile.rescue_day == day


static func claim(profile: Profile, day: int, kind: String) -> Profile:
	if not can_claim(profile, day, kind):
		return null
	var next := profile.copy()
	next.bump(day, "ad:" + kind)
	match kind:
		COIN:
			next.coins += COIN_AMOUNT
		GEM:
			next.gems += GEM_AMOUNT
		RESCUE_BOOST:
			next.coins += RESCUE_BOOST_AMOUNT
	return next
