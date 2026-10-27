class_name LuckySpin
## The daily lucky wheel: one free spin a day, eight slots, the big prize rare.
## Spinning on consecutive days builds a streak; the 7th day in a row adds gems.
## The rules pick nothing themselves: the slot comes from a RandomProvider.

const SLOTS := [
	{"kind": Reward.COINS, "amount": 100, "weight": 26},
	{"kind": Reward.COINS, "amount": 250, "weight": 22},
	{"kind": Reward.GEMS, "amount": 5, "weight": 10},
	{"kind": Reward.COINS, "amount": 500, "weight": 16},
	{"kind": Reward.XP, "amount": 80, "weight": 12},
	{"kind": Reward.COINS, "amount": 1000, "weight": 8},
	{"kind": Reward.GEMS, "amount": 15, "weight": 5},
	{"kind": Reward.COINS, "amount": 50000, "weight": 1},
]
const STREAK_DAYS := 7
const STREAK_GEMS := 20


## A slot, weighted so small prizes are common and the jackpot is rare.
static func pick(random: RandomProvider) -> int:
	var total := 0
	for slot: Dictionary in SLOTS:
		total += slot.weight
	var roll := random.next_int(1, total)
	for i in SLOTS.size():
		roll -= SLOTS[i].weight
		if roll <= 0:
			return i
	return 0


static func reward(slot: int) -> Reward:
	var s: Dictionary = SLOTS[slot]
	return Reward.new(s.kind, s.amount)


## The day of the 7-day streak a spin on `day` would count as (1 to 7).
static func streak_day(profile: Profile, day: int) -> int:
	return (Progression.daily_streak_on(profile, day) - 1) % STREAK_DAYS + 1


## Spins on `day`, landing on `slot`. Returns the new profile, or null if today's
## spin is used.
static func spin(profile: Profile, day: int, slot: int) -> Profile:
	if not Progression.daily_available(profile, day) or slot < 0 or slot >= SLOTS.size():
		return null
	var streak := Progression.daily_streak_on(profile, day)
	var next := Progression.grant(profile, reward(slot))
	if streak % STREAK_DAYS == 0:
		next = Progression.grant(next, Reward.gems(STREAK_GEMS))
	next.daily_day = day
	next.daily_streak = streak
	return next
