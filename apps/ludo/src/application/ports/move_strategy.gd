class_name MoveStrategy
extends RefCounted
## Port: one way of choosing a move for the computer. A new difficulty is a new
## MoveStrategy subclass; existing ones never change (open/closed).


## Picks one of `moves` (never empty).
func select_move(_state: GameState, moves: Array[Move]) -> Move:
	assert(false, "MoveStrategy.select_move must be overridden")
	return moves[0]
