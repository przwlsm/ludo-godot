class_name Progression
## The shared earning and spending rules: granting XP (level, season pass and
## Piggy Bank together), season pass claims, buying and equipping cosmetics.
## Every function takes a Profile and returns a new one, or null when the action
## is not allowed (claiming twice, too few gems). Feature rules live in their
## own classes (DailyGift, LuckySpin, Missions, OfflineReward, ...).


## Adds XP the way the server's grant_xp does: it raises the level (paying each
## level reached), fills the season pass and puts the same number of coins in
## the Piggy Bank.
static func grant_xp(profile: Profile, amount: int) -> Profile:
	if amount <= 0:
		return profile
	var next := profile.copy()
	var bonus := Leveling.rewards_between(profile.xp, profile.xp + amount)
	next.xp += amount
	next.coins += bonus.coins
	next.gems += bonus.gems
	next.pass_xp = mini(RoyalPass.MAX_XP, profile.pass_xp + amount)
	next.piggy_coins = PiggyBank.fill(profile.piggy_coins, amount)
	return next


## Adds a reward (coins, gems, XP or an item) to a copy of the profile.
static func grant(profile: Profile, reward: Reward) -> Profile:
	if reward.kind == Reward.XP:
		return grant_xp(profile, reward.amount)
	var next := profile.copy()
	match reward.kind:
		Reward.COINS:
			next.coins += reward.amount
		Reward.GEMS:
			next.gems += reward.amount
		Reward.ITEM:
			if not next.owned.has(reward.item_id):
				next.owned.append(reward.item_id)
	return next


## A new season starts the pass over; wallet, level and cosmetics are kept.
static func start_season(profile: Profile, season: int) -> Profile:
	if profile.season == season:
		return profile
	var next := profile.copy()
	next.season = season
	next.pass_xp = 0
	next.royal = false
	next.claimed_free.clear()
	next.claimed_royal.clear()
	return next


static func can_claim(profile: Profile, tier: int, royal: bool) -> bool:
	if tier < 1 or tier > RoyalPass.tier_reached(profile.pass_xp):
		return false
	if royal:
		return profile.royal and not profile.claimed_royal.has(tier)
	return not profile.claimed_free.has(tier)


static func claim_tier(profile: Profile, tier: int, royal: bool) -> Profile:
	if not can_claim(profile, tier, royal):
		return null
	var next := profile
	for reward in RoyalPass.rewards(tier, royal):
		next = grant(next, reward)
	next = next.copy()
	if royal:
		next.claimed_royal.append(tier)
	else:
		next.claimed_free.append(tier)
	return next


## Every reward the player could claim right now, as [tier, royal] pairs.
static func claimable(profile: Profile) -> Array:
	var out := []
	for tier in range(1, RoyalPass.tier_reached(profile.pass_xp) + 1):
		if can_claim(profile, tier, false):
			out.append([tier, false])
		if can_claim(profile, tier, true):
			out.append([tier, true])
	return out


static func unlock_royal(profile: Profile) -> Profile:
	if profile.royal or profile.gems < RoyalPass.ROYAL_GEMS:
		return null
	var next := profile.copy()
	next.gems -= RoyalPass.ROYAL_GEMS
	next.royal = true
	return next


## Buys a store item with coins or gems. Null if it is owned, not for sale, or
## the player cannot afford it.
static func buy(profile: Profile, item_id: String) -> Profile:
	var price := Cosmetics.price_of(item_id)
	if price <= 0 or profile.owns(item_id):
		return null
	var gems := Cosmetics.currency_of(item_id) == Cosmetics.GEMS
	if (profile.gems if gems else profile.coins) < price:
		return null
	var next := profile.copy()
	if gems:
		next.gems -= price
	else:
		next.coins -= price
	next.owned.append(item_id)
	return next


static func equip(profile: Profile, item_id: String) -> Profile:
	if not profile.owns(item_id):
		return null
	var next := profile.copy()
	match Cosmetics.kind_of(item_id):
		Cosmetics.BOARD:
			next.board = item_id
		Cosmetics.DICE:
			next.dice = item_id
		Cosmetics.TABLE:
			next.table = item_id
		Cosmetics.PAWN:
			next.pawn = item_id
		_:
			return null
	return next


## The same profile under a new name (tidied, see Profile.clean_name).
static func rename(profile: Profile, new_name: String) -> Profile:
	var next := profile.copy()
	next.name = Profile.clean_name(new_name)
	return next
