class_name HeuristicMoveStrategy
extends MoveStrategy
## "Smart": a fixed priority order rather than a search. Capture (the most coins)
## > finish a coin > leave the yard > advance the coin furthest along.


func select_move(state: GameState, moves: Array[Move]) -> Move:
	var best_capture: Move = null
	for move in moves:
		if move.captured_ids.size() > 0 and (
			best_capture == null or move.captured_ids.size() > best_capture.captured_ids.size()
		):
			best_capture = move
	if best_capture != null:
		return best_capture

	var finish := LudoBoard.finish_progress(state.player_count())
	for move in moves:
		if move.to_progress == finish:
			return move

	for move in moves:
		if move.from_progress == Piece.YARD:
			return move

	var furthest := moves[0]
	for move in moves:
		if move.from_progress > furthest.from_progress:
			furthest = move
	return furthest
