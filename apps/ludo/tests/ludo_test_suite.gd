class_name LudoTestSuite
extends TestSuite
## Ludo helpers on top of the shared TestSuite (addons/godot_kit): ready-made
## games and coin positions.


## A four-seat classic game (RED, GREEN, YELLOW, BLUE).
func classic_game(variant := GameVariant.CLASSIC, teams := false) -> GameState:
	var colors: Array[String] = []
	colors.assign(PlayerColors.CLASSIC)
	return GameEngine.create_game(colors, teams, variant)


## Copy of `state` with some coins moved, e.g. {"RED-0": 5, "GREEN-1": 57}.
func place(state: GameState, progress_by_id: Dictionary) -> GameState:
	var next := state.copy()
	var players: Array[Player] = []
	for player in state.players:
		var pieces: Array[Piece] = []
		for piece in player.pieces:
			pieces.append(piece.with_progress(progress_by_id.get(piece.id, piece.progress)))
		players.append(Player.new(player.color, pieces))
	next.players = players
	return next


## Copy of `state` with `roll` waiting to be used.
func rolled(state: GameState, roll: int, sixes := 0) -> GameState:
	var next := state.copy()
	next.last_roll = roll
	next.consecutive_sixes = sixes
	return next


func move_of(moves: Array[Move], piece_id: String) -> Move:
	for move in moves:
		if move.piece_id == piece_id:
			return move
	return null
