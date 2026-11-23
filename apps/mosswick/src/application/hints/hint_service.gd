class_name HintService
extends RefCounted
## Finds the next hint and charges one lamp for it (spec §4).

var _strategies: Array[HintStrategy]
var _wallet: Wallet


## Strategies in the order to ask them.
func _init(strategies: Array[HintStrategy], wallet: Wallet) -> void:
	_strategies = strategies
	_wallet = wallet


func can_afford() -> bool:
	return _wallet.lamps > 0


## The hint for this board without paying, or null when there is none.
## Reads only immutable data, so it may run on a worker thread.
func peek(state: BoardState) -> Hint:
	for strategy in _strategies:
		var hint := strategy.find(state)
		if hint != null:
			return hint
	return null


## Charges one lamp for a hint found with peek(). False (nothing spent) when
## there is no lamp left.
func pay() -> bool:
	return _wallet.spend_lamp()


## The hint, paid with one lamp. Null (and nothing spent) when there is no hint
## or no lamp.
func take(state: BoardState) -> Hint:
	if not can_afford():
		return null
	var hint := peek(state)
	if hint == null or not _wallet.spend_lamp():
		return null
	return hint
