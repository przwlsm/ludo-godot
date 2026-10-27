class_name GameEngine
## The turn rules. Every function takes a GameState and returns a new one; the
## input is never changed. Functions return null for an action that is not allowed
## (rolling twice, an illegal move), so callers, including a future server, can
## reject it.

const PIECES_PER_PLAYER := 4
const MAX_CONSECUTIVE_SIXES := 3


## A new board, or null if the colours are not 2 to 8 distinct seats.
static func create_game(colors: Array[String], teams := false, variant := GameVariant.CLASSIC) -> GameState:
	var count := colors.size()
	var allowed: Array = PlayerColors.ALL.slice(0, maxi(4, count))
	var seen := {}
	for color in colors:
		if not allowed.has(color) or seen.has(color):
			push_error("Ludo requires 2 to 8 distinct players")
			return null
		seen[color] = true
	if count < 2 or count > 8:
		push_error("Ludo requires 2 to 8 distinct players")
		return null

	var state := GameState.new()
	for color in colors:
		var pieces: Array[Piece] = []
		for i in PIECES_PER_PLAYER:
			pieces.append(Piece.new("%s-%d" % [color, i], color))
		state.players.append(Player.new(color, pieces))
	# Points is scored per seat, so it is never played in pairs.
	state.teams = teams and count == 4 and variant != GameVariant.POINTS
	GameVariant.apply_rules(state, variant)
	return state


## Whose coins the player on turn moves: their own, or in a team game once all of
## theirs are home, their partner's.
static func controlled_color(state: GameState) -> String:
	var player := state.current_player()
	var partner := state.partner_of(player.color)
	if partner != "" and player.has_won(state.player_count()):
		return partner
	return player.color


static func roll_dice(state: GameState, random: RandomProvider) -> GameState:
	if state.finished or state.last_roll != 0:
		return null
	var value := random.next_int(1, 6)
	var next := state.copy()
	next.last_roll = value
	next.consecutive_sixes = state.consecutive_sixes + 1 if value == 6 else 0
	return next


## Legal moves for the roll waiting to be used. Three sixes in a row void the turn,
## modelled as "no moves", so callers only ever need one branch:
## no moves -> end_turn_without_move().
static func valid_moves(state: GameState) -> Array[Move]:
	if state.last_roll == 0 or state.consecutive_sixes >= MAX_CONSECUTIVE_SIXES:
		var none: Array[Move] = []
		return none
	var color := controlled_color(state)
	var partner := state.partner_of(color)
	var friends: Array = [] if partner == "" else [partner]
	return MoveValidator.valid_moves(
		state.players, color, state.last_roll, friends, not GameVariant.may_enter_home(state, color)
	)


static func end_turn_without_move(state: GameState) -> GameState:
	var next := state.copy()
	next.last_roll = 0
	if _count_turn(next):
		return next
	next.current_index = (state.current_index + 1) % state.player_count()
	next.consecutive_sixes = 0
	return next


## Applies a move after re-checking it is legal right now. Returns null for an
## illegal move. This is the function a server would reuse to validate a remote
## player's claimed move, so it never trusts its input.
static func apply_move(state: GameState, move: Move) -> GameState:
	if state.finished:
		return null
	var legal: Move = null
	for candidate in valid_moves(state):
		if candidate.piece_id == move.piece_id and candidate.to_progress == move.to_progress:
			legal = candidate
			break
	if legal == null:
		return null

	var count := state.player_count()
	var finish := LudoBoard.finish_progress(count)
	var rolled_six := state.last_roll == 6
	var captured := legal.captured_ids

	var next := state.copy()
	var players: Array[Player] = []
	for player in state.players:
		var pieces: Array[Piece] = []
		for piece in player.pieces:
			if piece.id == legal.piece_id:
				pieces.append(piece.with_progress(legal.to_progress))
			elif captured.has(piece.id):
				pieces.append(piece.with_progress(Piece.YARD))
			else:
				pieces.append(piece)
		players.append(Player.new(player.color, pieces))
	next.players = players
	next.last_roll = 0

	# Kill & Go: a first capture unlocks this colour's home column for good.
	var mover_color := state.piece_by_id(legal.piece_id).color
	if state.kill_to_enter and not captured.is_empty() and not state.hunters.has(mover_color):
		next.hunters.append(mover_color)

	# Points: every step, capture and coin home scores for the seat on turn.
	if GameVariant.is_points(state):
		if next.scores.size() < count:
			next.scores.resize(count)
		next.scores[state.current_index] += (
			GameVariant.POINTS_PER_STEP * maxi(1, legal.to_progress - legal.from_progress)
			+ GameVariant.POINTS_PER_CAPTURE * captured.size()
			+ (GameVariant.POINTS_PER_HOME if legal.to_progress == finish else 0)
		)

	var winner := WinConditionChecker.find_winner(
		players, state.is_team_game(), state.current_player().color, state.goal
	)
	if winner != "":
		next.finished = true
		next.winner = winner
		return next

	var bonus_turn := state.consecutive_sixes < MAX_CONSECUTIVE_SIXES and (
		rolled_six or not captured.is_empty() or legal.to_progress == finish
	)
	if bonus_turn:
		return next

	if _count_turn(next):
		return next
	next.current_index = (state.current_index + 1) % count
	next.consecutive_sixes = 0
	return next


## Points mode: a turn is passing, so count it. Once every player has had their
## turns, the highest score wins. Changes `next` (always a fresh copy) and returns
## whether the game ended.
static func _count_turn(next: GameState) -> bool:
	if not GameVariant.is_points(next):
		return false
	next.turns += 1
	if next.turns < next.turn_limit * next.player_count():
		return false
	next.winner = GameVariant.points_leader(next)
	next.finished = true
	for i in next.player_count():
		if next.players[i].color == next.winner:
			next.current_index = i
	return true
