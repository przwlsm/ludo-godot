class_name WeeklyTournament
## The weekly tournament and its leagues, mirroring the reference app:
## every match scores (3 for a win, 1 otherwise), the week's leaderboard pays by
## rank, and the week's points move the player up or down a league division.
## Rivals are computer players whose points build up over the week; their
## numbers come from a hash of the week, so the board is the same every time it
## is opened, with no randomness in the rules.

const WIN_POINTS := 3
const PLAYED_POINTS := 1
## Computer rivals on the board besides the player.
const RIVALS := 29

const DIVISIONS := ["Bronze", "Silver", "Gold", "Diamond", "Legend"]
const DIVISION_COLORS := ["#d99a5b", "#9aa8bd", "#f5b014", "#38bdf8", "#a855f7"]
## Points in a week that promote (none from Legend) or relegate (none from Bronze).
const PROMOTE_AT := [15, 20, 25, 30, -1]
const DEMOTE_BELOW := [-1, 5, 8, 10, 12]
## Gems the first arrival in a division pays (index = division - 1).
const PROMOTION_GEMS := [0, 15, 25, 40, 60]
## Typical weekly points of a rival, per division.
const RIVAL_PACE := [12, 16, 20, 26, 32]


## Prize for a final rank. Mirrors the reference's tournament_prize.
static func prize(rank: int) -> Dictionary:
	if rank == 1:
		return {"coins": 3000, "gems": 60}
	if rank <= 3:
		return {"coins": 1500, "gems": 30}
	if rank <= 10:
		return {"coins": 800, "gems": 15}
	if rank <= 50:
		return {"coins": 300, "gems": 5}
	return {"coins": 100, "gems": 0}


static func division_name(division: int) -> String:
	return DIVISIONS[clampi(division, 1, DIVISIONS.size()) - 1]


static func record_match(state: TournamentState, won: bool) -> TournamentState:
	var next := state.copy()
	next.games += 1
	if won:
		next.wins += 1
	next.points += WIN_POINTS if won else PLAYED_POINTS
	return next


## The rivals' names and points at `progress` (0 at the week's start, 1 at its
## end), for the player's week and division.
static func rivals(week: int, division: int, progress: float) -> Array:
	var out := []
	var pace: int = RIVAL_PACE[clampi(division, 1, 5) - 1]
	# Stepping through the names by 7 (coprime with their count) keeps them distinct.
	var first := _hash(week, 9973) % BotNames.ALL.size()
	for i in RIVALS:
		var h := _hash(week, i)
		var name: String = BotNames.ALL[(first + i * 7) % BotNames.ALL.size()]
		# A spread from quiet weeks to big ones, a few rivals far ahead.
		var skew := float(h % 1000) / 1000.0
		var target := int(round(pace * (0.25 + 1.9 * skew * skew)))
		var speed := 0.7 + float((h >> 11) % 70) / 100.0
		var points := int(floor(target * pow(clampf(progress, 0.0, 1.0), speed)))
		out.append({"name": name, "points": points, "you": false})
	return out


## The full board, best first. The player wins ties.
static func standings(state: TournamentState, progress: float, player_name := "You") -> Array:
	var board := rivals(state.week, state.division, progress)
	board.append({"name": player_name, "points": state.points, "you": true})
	board.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.points != b.points:
			return a.points > b.points
		return a.you and not b.you
	)
	return board


static func rank(state: TournamentState, progress: float) -> int:
	var board := standings(state, progress)
	for i in board.size():
		if board[i].you:
			return i + 1
	return board.size()


## Moves the state into `week`. A week the player played in is settled first:
## final rank, prize, and the league move. A quiet week just rolls over.
static func settle(state: TournamentState, week: int) -> TournamentState:
	if week == state.week:
		return state
	var next := state.copy()
	next.week = week
	next.points = 0
	next.wins = 0
	next.games = 0
	if state.games == 0:
		return next
	var final_rank := rank(state, 1.0)
	var won: Dictionary = prize(final_rank)
	var to := state.division
	if PROMOTE_AT[state.division - 1] > 0 and state.points >= PROMOTE_AT[state.division - 1]:
		to += 1
	elif DEMOTE_BELOW[state.division - 1] > 0 and state.points < DEMOTE_BELOW[state.division - 1]:
		to -= 1
	var gems: int = won.gems
	if to > state.best_division:
		gems += PROMOTION_GEMS[to - 1]
		next.best_division = to
	next.division = to
	next.last = {
		"week": state.week, "rank": final_rank, "points": state.points,
		"coins": won.coins, "gems": gems, "from": state.division, "to": to, "claimed": false,
	}
	return next


## Marks last week's prize claimed and returns [state, rewards], or [] if there
## is nothing to claim.
static func claim(state: TournamentState) -> Array:
	if state.last.is_empty() or state.last.claimed:
		return []
	var next := state.copy()
	next.last.claimed = true
	var rewards: Array[Reward] = [Reward.coins(state.last.coins)]
	if state.last.gems > 0:
		rewards.append(Reward.gems(state.last.gems))
	return [next, rewards]


## A small, stable integer hash (no randomness): the same inputs always give
## the same rival.
static func _hash(a: int, b: int) -> int:
	var x := (a * 73856093) ^ (b * 19349663) ^ 0x5bd1e995
	x = (x ^ (x >> 13)) * 0x2545f491
	x = x ^ (x >> 16)
	return absi(x) % 2147483647
