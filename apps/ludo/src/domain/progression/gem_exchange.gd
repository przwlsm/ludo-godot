class_name GemExchange
## Gems to coins, one way (spec section 7, server convert_gems): 200 coins a
## gem, in bundles of 10, 50 or 250 gems.

const RATE := 200
const BUNDLES := [10, 50, 250]


static func can_convert(profile: Profile, gems: int) -> bool:
	return BUNDLES.has(gems) and profile.gems >= gems


static func convert(profile: Profile, gems: int) -> Profile:
	if not can_convert(profile, gems):
		return null
	var next := profile.copy()
	next.gems -= gems
	next.coins += gems * RATE
	return next
