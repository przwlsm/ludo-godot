class_name RandomMoveStrategy
extends MoveStrategy
## "Easy": any legal move, chosen at random. Bot behaviour only; dice rolls never
## use this.

var _random: RandomProvider


func _init(random: RandomProvider) -> void:
	_random = random


func select_move(_state: GameState, moves: Array[Move]) -> Move:
	return moves[_random.next_int(0, moves.size() - 1)]
