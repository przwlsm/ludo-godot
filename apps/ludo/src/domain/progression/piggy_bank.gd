class_name PiggyBank
## The Piggy Bank (spec sections 6 and 12): every XP point puts one coin in,
## up to 15,000. It is bought with real money once it holds 1,000 or more and
## pays out whatever it holds.

const CAP := 15000
const BUYABLE_AT := 1000


## The bank after earning `xp`.
static func fill(coins: int, xp: int) -> int:
	return mini(CAP, coins + maxi(0, xp))


static func can_buy(profile: Profile) -> bool:
	return profile.piggy_coins >= BUYABLE_AT


## Pays the bank into the wallet and empties it (after a verified purchase).
static func break_open(profile: Profile) -> Profile:
	if not can_buy(profile):
		return null
	var next := profile.copy()
	next.coins += next.piggy_coins
	next.piggy_coins = 0
	return next
