class_name MoveValidator
## Which moves are legal right now. Pure functions; nothing is changed.
## `friends` are colours on the mover's side in a team game: their coins are never
## captured and never block, exactly like the mover's own.


static func valid_moves(
	players: Array[Player], color: String, die: int, friends: Array = [], home_locked := false
) -> Array[Move]:
	var moves: Array[Move] = []
	var count := players.size()
	for player in players:
		if player.color != color:
			continue
		for piece in player.pieces:
			if piece.has_finished(count):
				continue
			var move := move_for_piece(players, piece, die, friends, home_locked)
			if move != null:
				moves.append(move)
	return moves


## The legal move for one coin with this roll, or null.
static func move_for_piece(
	players: Array[Player], piece: Piece, die: int, friends: Array = [], home_locked := false
) -> Move:
	var count := players.size()
	var to := -1
	if piece.is_in_yard():
		if die == 6:
			to = 1
	else:
		to = piece.progress + die
	if to < 0 or to > LudoBoard.finish_progress(count):
		return null
	# Kill & Go: no entering the home column before this player has captured.
	if home_locked and to >= LudoBoard.track_length(count):
		return null

	var square := LudoBoard.track_square(piece.color, to, count)
	if square < 0:
		return Move.new(piece.id, piece.progress, to)
	if _is_blocked(players, square, piece.color, friends):
		return null
	return Move.new(piece.id, piece.progress, to, _captured_ids(players, square, piece.color, friends))


## The genuinely different choices among one player's moves. Coins stacked on the
## same square (or all waiting in the yard) make identical moves, so they count once.
static func distinct_moves(moves: Array[Move]) -> Array[Move]:
	var seen := {}
	var out: Array[Move] = []
	for move in moves:
		var key := "%d>%d" % [move.from_progress, move.to_progress]
		if seen.has(key):
			continue
		seen[key] = true
		out.append(move)
	return out


static func _pieces_at_square(players: Array[Player], square: int) -> Array[Piece]:
	var count := players.size()
	var out: Array[Piece] = []
	for player in players:
		for piece in player.pieces:
			if LudoBoard.track_square(piece.color, piece.progress, count) == square:
				out.append(piece)
	return out


static func _opponent_counts(occupants: Array[Piece], mover: String, friends: Array) -> Dictionary:
	var counts := {}
	for piece in occupants:
		if piece.color == mover or friends.has(piece.color):
			continue
		counts[piece.color] = counts.get(piece.color, 0) + 1
	return counts


## Two or more coins of one opponent colour on a square form a block nobody else
## may land on.
static func _is_blocked(players: Array[Player], square: int, mover: String, friends: Array) -> bool:
	var counts := _opponent_counts(_pieces_at_square(players, square), mover, friends)
	for value in counts.values():
		if value >= 2:
			return true
	return false


## A lone opponent coin on the landing square goes back to its yard. Safe squares
## never allow captures.
static func _captured_ids(players: Array[Player], square: int, mover: String, friends: Array) -> Array[String]:
	var out: Array[String] = []
	if LudoBoard.is_safe_square(square, players.size()):
		return out
	var occupants := _pieces_at_square(players, square)
	var counts := _opponent_counts(occupants, mover, friends)
	for piece in occupants:
		if counts.get(piece.color, 0) == 1:
			out.append(piece.id)
	return out
