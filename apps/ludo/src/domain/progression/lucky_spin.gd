class_name LuckySpin
## The lucky wheel (spec section 7, server spin_daily): four spins a UTC day.
## The first is free; each extra costs 5 gems, or uses a spin-ad credit, or is
## free for Ludo Club members. The day's first spin builds the spin streak, and
## every 7th day in a row adds 25 gems. The slots, their order and their odds
## match the server's, so the wheel lands where the server says. The rules pick
## nothing themselves: the roll comes from a RandomProvider.

## In wheel order (the server's slot index); weights are out of 100.
const SLOTS := [
	{"kind": Reward.COINS, "amount": 100, "weight": 35},
	{"kind": Reward.COINS, "amount": 250, "weight": 28},
	{"kind": Reward.COINS, "amount": 500, "weight": 17},
	{"kind": Reward.COINS, "amount": 1000, "weight": 5},
	{"kind": Reward.GEMS, "amount": 5, "weight": 5},
	{"kind": Reward.GEMS, "amount": 15, "weight": 2},
	{"kind": Reward.XP, "amount": 80, "weight": 8},
]
const PER_DAY := 4
const EXTRA_GEMS := 5
const STREAK_DAYS := 7
const STREAK_GEMS := 25

## How the next spin is paid for.
const FREE := "free"
const CLUB := "club"
const AD := "ad"
const GEMS := "gems"
const NONE := "none"


## A slot for a roll of 0 to 99, by weight.
static func slot_for(roll: int) -> int:
	var rest := clampi(roll, 0, 99)
	for i in SLOTS.size():
		rest -= SLOTS[i].weight
		if rest < 0:
			return i
	return SLOTS.size() - 1


static func pick(random: RandomProvider) -> int:
	return slot_for(random.next_int(0, 99))


static func reward(slot: int) -> Reward:
	var s: Dictionary = SLOTS[slot]
	return Reward.new(s.kind, s.amount)


static func spins_used(profile: Profile, day: int) -> int:
	return profile.count_on(day, "spins")


static func spins_left(profile: Profile, day: int) -> int:
	return maxi(0, PER_DAY - spins_used(profile, day))


## FREE, CLUB, AD (a spin-ad credit), GEMS, or NONE when today's spins are used
## (GEMS is returned even when the player can't afford it; see can_spin).
static func next_cost(profile: Profile, day: int) -> String:
	var used := spins_used(profile, day)
	if used >= PER_DAY:
		return NONE
	if used == 0:
		return FREE
	if profile.is_club(day):
		return CLUB
	if profile.count_on(day, "ad_spins") < AdRewards.used(profile, day, AdRewards.SPIN):
		return AD
	return GEMS


static func can_spin(profile: Profile, day: int) -> bool:
	var cost := next_cost(profile, day)
	return cost != NONE and (cost != GEMS or profile.gems >= EXTRA_GEMS)


## The streak the day's first spin on `day` would reach.
static func streak_on(profile: Profile, day: int) -> int:
	return profile.spin_streak + 1 if profile.spin_day == day - 1 else 1


## Spins on `day`, landing on `slot`. Returns the new profile, or null when the
## spin isn't allowed. Spinning counts for the spin mission.
static func spin(profile: Profile, day: int, slot: int) -> Profile:
	if not can_spin(profile, day) or slot < 0 or slot >= SLOTS.size():
		return null
	var next := profile.copy()
	match next_cost(profile, day):
		FREE:
			next.spin_streak = streak_on(profile, day)
			next.spin_day = day
			if next.spin_streak % STREAK_DAYS == 0:
				next.gems += STREAK_GEMS
		AD:
			next.bump(day, "ad_spins")
		GEMS:
			next.gems -= EXTRA_GEMS
	next.bump(day, "spins")
	next = Progression.grant(next, reward(slot))
	return Missions.record(next, day, {Missions.SPIN: 1})
