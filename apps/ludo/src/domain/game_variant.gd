class_name GameVariant
## The ways to play. Classic is the full game; Quick ends once one player has
## 1 (or 2) coins home; Kill & Go keeps coins out of the home column until their
## player has captured; Points gives everyone the same number of turns and scores
## each step, capture and coin home.

const CLASSIC := "classic"
const QUICK1 := "quick1"
const QUICK2 := "quick2"
const KILL := "kill"
const POINTS := "points"
const ALL := [CLASSIC, QUICK1, QUICK2, KILL, POINTS]

const POINTS_TURNS := 12
const POINTS_PER_STEP := 1
const POINTS_PER_CAPTURE := 10
const POINTS_PER_HOME := 20

const INFO := {
	CLASSIC: {"title": "Classic", "description": "Bring all four coins home to win."},
	QUICK1: {"title": "Quick: 1 coin", "description": "The first coin home wins."},
	QUICK2: {"title": "Quick: 2 coins", "description": "The first player with two coins home wins."},
	KILL: {"title": "Kill & Go", "description": "Capture a coin before yours can enter the home path."},
	POINTS: {"title": "Points: 12 turns", "description": "Steps score 1, captures 10, coins home 20. Highest score wins."},
}


## Sets the rule fields a new board starts with. Only called while creating a game.
static func apply_rules(state: GameState, variant: String) -> void:
	match variant:
		QUICK1:
			state.goal = 1
		QUICK2:
			state.goal = 2
		KILL:
			state.kill_to_enter = true
		POINTS:
			state.turn_limit = POINTS_TURNS
			state.turns = 0
			state.scores.resize(state.players.size())
			state.scores.fill(0)


static func variant_of(state: GameState) -> String:
	if is_points(state):
		return POINTS
	if state.kill_to_enter:
		return KILL
	if state.goal == 1:
		return QUICK1
	if state.goal == 2:
		return QUICK2
	return CLASSIC


static func is_points(state: GameState) -> bool:
	return state.turn_limit > 0


## In Kill & Go, whether `color` has captured and so may enter its home column.
static func may_enter_home(state: GameState, color: String) -> bool:
	return not state.kill_to_enter or state.hunters.has(color)


## Points mode's winner once the turns are spent: highest score, then most coins
## home, then furthest coins, then the earlier seat.
static func points_leader(state: GameState) -> String:
	var count := state.player_count()
	var best := 0
	for i in range(1, count):
		var a := state.players[i]
		var b := state.players[best]
		var score_a := _score(state, i)
		var score_b := _score(state, best)
		if score_a > score_b or (score_a == score_b and (
			a.coins_home(count) > b.coins_home(count)
			or (a.coins_home(count) == b.coins_home(count) and a.total_progress() > b.total_progress())
		)):
			best = i
	return state.players[best].color


## Finishing order for the results screen: the winner (and partner) first, then
## everyone else by score, coins home and distance travelled.
static func standings(state: GameState) -> Array[String]:
	var count := state.player_count()
	var winner_index := -1
	for i in count:
		if state.players[i].color == state.winner:
			winner_index = i
	var partner := ""
	if state.teams and winner_index >= 0:
		partner = state.players[(winner_index + 2) % 4].color

	var order: Array[int] = []
	for i in count:
		order.append(i)
	order.sort_custom(func(ia: int, ib: int) -> bool:
		var a := state.players[ia]
		var b := state.players[ib]
		var rank_a := _rank(a.color, state.winner, partner)
		var rank_b := _rank(b.color, state.winner, partner)
		if rank_a != rank_b:
			return rank_a < rank_b
		if _score(state, ia) != _score(state, ib):
			return _score(state, ia) > _score(state, ib)
		if a.coins_home(count) != b.coins_home(count):
			return a.coins_home(count) > b.coins_home(count)
		return a.total_progress() > b.total_progress()
	)

	var out: Array[String] = []
	for i in order:
		out.append(state.players[i].color)
	return out


static func _score(state: GameState, index: int) -> int:
	return state.scores[index] if index < state.scores.size() else 0


static func _rank(color: String, winner: String, partner: String) -> int:
	if color == winner:
		return 0
	if color == partner:
		return 1
	return 2
