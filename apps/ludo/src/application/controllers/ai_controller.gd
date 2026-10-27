class_name AIController
extends PlayerController
## The computer. How it plays is entirely up to the strategy it is given.

var _strategy: MoveStrategy


func _init(strategy: MoveStrategy) -> void:
	_strategy = strategy


func select_move(state: GameState, moves: Array[Move]) -> Move:
	return _strategy.select_move(state, moves)
