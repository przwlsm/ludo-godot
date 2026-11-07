class_name Rescue
## The comeback rescue (spec section 7, server claim_rescue): a player with
## fewer than 100 coins can take 300, once per UTC day. After it, one rescue-boost
## ad pays 500 more (AdRewards).

const BELOW := 100
const COINS := 300


static func can_claim(profile: Profile, day: int) -> bool:
	return profile.coins < BELOW and profile.rescue_day < day


static func claim(profile: Profile, day: int) -> Profile:
	if not can_claim(profile, day):
		return null
	var next := profile.copy()
	next.coins += COINS
	next.rescue_day = day
	return next
