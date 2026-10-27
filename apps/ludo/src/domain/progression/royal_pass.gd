class_name RoyalPass
## The Royal Pass: a season of 30 tiers climbed with XP from matches. Every tier
## pays on the free track; the Royal track pays more and holds the best boards
## and dice, and is unlocked once per season with gems.

const TIERS := 30
const TIER_XP := 150
const ROYAL_GEMS := 300
## Coins to buy one tier's worth of XP.
const TIER_COINS := 600

const FREE_ITEMS := {5: "ruby", 10: "ocean", 15: "mint", 20: "forest", 25: "gold", 30: "sunset"}
const ROYAL_ITEMS := {
	1: "royal-dice", 5: "neon", 10: "galaxy", 15: "heritage", 20: "midnight", 25: "obsidian", 30: "royal",
}

## XP that fills every tier; XP past this is not kept.
const MAX_XP := TIERS * TIER_XP


static func tier_reached(xp: int) -> int:
	return mini(TIERS, xp / TIER_XP)


## XP earned inside the tier being climbed (a full bar once the pass is complete).
static func xp_into_tier(xp: int) -> int:
	return TIER_XP if tier_reached(xp) >= TIERS else xp % TIER_XP


static func reward(tier: int, royal: bool) -> Reward:
	var items: Dictionary = ROYAL_ITEMS if royal else FREE_ITEMS
	if items.has(tier):
		return Reward.item(items[tier])
	if royal:
		return Reward.gems(15) if tier % 3 == 0 else Reward.coins(150 + 20 * tier)
	return Reward.gems(5) if tier % 4 == 0 else Reward.coins(60 + 10 * tier)


## The tier (1 to 30) whose reward is `item_id`, and on which track, or {} if no
## tier pays it.
static func tier_of_item(item_id: String) -> Dictionary:
	for tier: int in FREE_ITEMS:
		if FREE_ITEMS[tier] == item_id:
			return {"tier": tier, "royal": false}
	for tier: int in ROYAL_ITEMS:
		if ROYAL_ITEMS[tier] == item_id:
			return {"tier": tier, "royal": true}
	return {}
