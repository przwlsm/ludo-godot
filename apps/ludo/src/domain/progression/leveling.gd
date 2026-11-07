class_name Leveling
## Levels from total XP (spec section 6, server level_info and grant_xp): level L
## needs 100 + 40 x (L - 1) XP to reach L + 1. Each level reached pays
## 100 + 20 x L coins and 2 gems, 10 more gems on every 5th level.

const FIRST_NEED := 100
const NEED_STEP := 40

## Title bands for the profile row: [from level, title].
const TITLES := [[30, "Grandmaster"], [20, "Master"], [10, "Pro Roller"], [5, "Roller"], [1, "Rookie"]]


## {level, into (XP inside this level), need (XP this level takes)}.
static func info(total_xp: int) -> Dictionary:
	var level := 1
	var need := FIRST_NEED
	var rest := maxi(0, total_xp)
	while rest >= need:
		rest -= need
		level += 1
		need = FIRST_NEED + NEED_STEP * (level - 1)
	return {"level": level, "into": rest, "need": need}


static func level_of(total_xp: int) -> int:
	return info(total_xp).level


## Total XP at which `level` starts.
static func xp_for(level: int) -> int:
	var total := 0
	for l in range(1, maxi(1, level)):
		total += FIRST_NEED + NEED_STEP * (l - 1)
	return total


## What reaching `level` pays.
static func level_reward(level: int) -> Dictionary:
	return {"coins": 100 + 20 * level, "gems": 2 + (10 if level % 5 == 0 else 0)}


## Coins and gems for every level reached going from `before` to `after` XP.
static func rewards_between(before: int, after: int) -> Dictionary:
	var coins := 0
	var gems := 0
	for level in range(level_of(before) + 1, level_of(after) + 1):
		var reward := level_reward(level)
		coins += reward.coins
		gems += reward.gems
	return {"coins": coins, "gems": gems}


static func title(level: int) -> String:
	for band: Array in TITLES:
		if level >= band[0]:
			return band[1]
	return "Rookie"
