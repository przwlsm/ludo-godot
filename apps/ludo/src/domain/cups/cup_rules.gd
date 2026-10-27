class_name CupRules
## Entering a cup, reporting the player's games, deciding the rivals' game, and
## paying out. Pure functions: they return new values, or null when an action
## is not allowed (entering without the coins, reporting out of turn).


## Pays the entry fee. Returns the profile after paying, or null.
static func pay_entry(profile: Profile, hall_id: String) -> Profile:
	var hall: Variant = Cups.hall(hall_id)
	if hall == null or profile.coins < hall.entry:
		return null
	var next := profile.copy()
	next.coins -= hall.entry
	return next


static func open(hall_id: String, rivals: Array[String], player_name := "You") -> CupBracket:
	var seat_names: Array[String] = [player_name]
	seat_names.append_array(rivals.slice(0, Cups.PLAYERS - 1))
	return CupBracket.new(hall_id, seat_names)


## The player's semi-final result. The other semi-final is played at the same
## time; `random` decides it. A player knocked out sees the final decided too.
static func report_semi(bracket: CupBracket, won: bool, random: RandomProvider) -> CupBracket:
	if bracket.stage() != CupBracket.SEMI:
		return null
	var next := bracket.copy()
	next.semi_winners = [0 if won else 1, random.next_int(2, 3)]
	if not won:
		next.final_winner = next.semi_winners[random.next_int(0, 1)]
	return next


static func report_final(bracket: CupBracket, won: bool) -> CupBracket:
	if bracket.stage() != CupBracket.FINAL:
		return null
	var next := bracket.copy()
	next.final_winner = 0 if won else next.semi_winners[1]
	return next


## What the player's finish pays: the champion gets the prize, the hall's gems
## and the throne; the runner-up gets the entry back.
static func payout(bracket: CupBracket) -> Array[Reward]:
	var hall: Dictionary = Cups.hall(bracket.hall_id)
	var out: Array[Reward] = []
	match bracket.placement():
		1:
			out.append(Reward.coins(hall.prize))
			out.append(Reward.gems(hall.gems))
		2:
			if hall.runner_up > 0:
				out.append(Reward.coins(hall.runner_up))
	return out


## Pays a finished cup into the profile once. Returns [profile, bracket], or
## an empty array if the cup is not finished or already paid.
static func award(profile: Profile, bracket: CupBracket) -> Array:
	if bracket.stage() != CupBracket.DONE or bracket.paid:
		return []
	var next := profile
	for reward in payout(bracket):
		next = Progression.grant(next, reward)
	if bracket.placement() == 1:
		next = next.copy()
		next.thrones[bracket.hall_id] = next.thrones.get(bracket.hall_id, 0) + 1
	var settled := bracket.copy()
	settled.paid = true
	return [next, settled]
