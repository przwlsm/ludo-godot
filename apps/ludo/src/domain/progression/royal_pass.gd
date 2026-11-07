class_name RoyalPass
## The season pass (spec section 7, server season_tier_reward): a calendar
## month of 30 tiers, 150 season XP each. Every tier pays coins on the free
## track, plus gems on every 5th; the premium (Royal) track pays more and is
## unlocked once per season for 250 gems.

const TIERS := 30
const TIER_XP := 150
const ROYAL_GEMS := 250

## XP that fills every tier; XP past this is not kept.
const MAX_XP := TIERS * TIER_XP


static func tier_reached(xp: int) -> int:
	return mini(TIERS, xp / TIER_XP)


## XP earned inside the tier being climbed (a full bar once the pass is complete).
static func xp_into_tier(xp: int) -> int:
	return TIER_XP if tier_reached(xp) >= TIERS else xp % TIER_XP


## {coins, gems} a tier pays on one track.
static func tier_reward(tier: int, royal: bool) -> Dictionary:
	if royal:
		return {"coins": 150 + 15 * tier, "gems": 50 if tier == TIERS else (10 if tier % 5 == 0 else 0)}
	return {"coins": 80 + 10 * tier, "gems": 15 if tier % 5 == 0 else 0}


## The same, as Rewards to grant or show (coins first, then any gems).
static func rewards(tier: int, royal: bool) -> Array[Reward]:
	var paid := tier_reward(tier, royal)
	var out: Array[Reward] = [Reward.coins(paid.coins)]
	if paid.gems > 0:
		out.append(Reward.gems(paid.gems))
	return out
