class_name Progression
## The rules for earning and spending: match rewards, Royal Pass claims, the
## daily streak (used by the lucky spin) and equipping cosmetics. Every function
## takes a Profile and returns a new one, or null when the action is not allowed
## (claiming twice, too few gems).

const WIN_XP := 90
const PLACED_XP := 50
const PLAYED_XP := 30
const XP_PER_CAPTURE := 4
const XP_PER_COIN_HOME := 6
const XP_PER_SIX := 1
const WIN_COINS := 150
const PLACED_COINS := 60
const PLAYED_COINS := 25
const COINS_PER_CAPTURE := 10
const WIN_GEMS := 5
const PLACED_GEMS := 1


## What a finished match pays. A win pays most; finishing in the top half of a
## 3 or 4 player table pays some; every match pays a little, plus bonuses for
## captures, coins home and sixes.
static func match_reward(placement: int, player_count: int, stats: MatchStats) -> MatchReward:
	var xp := PLAYED_XP
	var coins := PLAYED_COINS
	var gems := 0
	if placement == 1:
		xp = WIN_XP
		coins = WIN_COINS
		gems = WIN_GEMS
	elif player_count > 2 and placement <= player_count / 2:
		xp = PLACED_XP
		coins = PLACED_COINS
		gems = PLACED_GEMS
	xp += XP_PER_CAPTURE * stats.captures + XP_PER_COIN_HOME * stats.coins_home + XP_PER_SIX * stats.sixes
	coins += COINS_PER_CAPTURE * stats.captures
	return MatchReward.new(placement, xp, coins, gems)


static func apply_match(profile: Profile, reward: MatchReward) -> Profile:
	var next := profile.copy()
	next.games += 1
	if reward.won():
		next.wins += 1
		next.win_streak += 1
		next.best_streak = maxi(next.best_streak, next.win_streak)
	else:
		next.win_streak = 0
	next.coins += reward.coins
	next.gems += reward.gems
	next.pass_xp = mini(RoyalPass.MAX_XP, profile.pass_xp + reward.xp)
	return next


## A new season starts the pass over; wallet and cosmetics are kept.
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
	var next := grant(profile, RoyalPass.reward(tier, royal))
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


## Spends coins for one tier of XP. Not allowed once the pass is complete.
static func buy_tier(profile: Profile) -> Profile:
	if profile.coins < RoyalPass.TIER_COINS or profile.pass_xp >= RoyalPass.MAX_XP:
		return null
	var next := profile.copy()
	next.coins -= RoyalPass.TIER_COINS
	next.pass_xp = mini(RoyalPass.MAX_XP, profile.pass_xp + RoyalPass.TIER_XP)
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


static func daily_available(profile: Profile, day: int) -> bool:
	return day > profile.daily_day


## The streak the next claim on `day` would reach: one more after yesterday's
## claim, otherwise back to 1.
static func daily_streak_on(profile: Profile, day: int) -> int:
	return profile.daily_streak + 1 if profile.daily_day == day - 1 else 1


## Adds a reward (coins, gems or an item) to a copy of the profile.
static func grant(profile: Profile, reward: Reward) -> Profile:
	var next := profile.copy()
	match reward.kind:
		Reward.COINS:
			next.coins += reward.amount
		Reward.GEMS:
			next.gems += reward.amount
		Reward.XP:
			next.pass_xp = mini(RoyalPass.MAX_XP, next.pass_xp + reward.amount)
		Reward.ITEM:
			if not next.owned.has(reward.item_id):
				next.owned.append(reward.item_id)
	return next
