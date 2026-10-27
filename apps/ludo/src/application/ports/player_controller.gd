class_name PlayerController
extends RefCounted
## Port: who decides for a seat. The session treats every controller the same way;
## a human answers through the screen, the computer answers at once. A future
## RemoteController for online play slots in the same way.


## True when the decision comes from a person tapping the screen.
func is_human() -> bool:
	return false


## Chooses a move immediately. Only called when is_human() is false.
func select_move(_state: GameState, moves: Array[Move]) -> Move:
	return moves[0]
