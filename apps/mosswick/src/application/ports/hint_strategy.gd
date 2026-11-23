class_name HintStrategy
extends RefCounted
## Port: one way of finding a hint. HintService asks its strategies in order and
## shows the first answer, so a new kind of hint is a new subclass.


## A hint for this board, or null when this strategy has nothing to say.
func find(_state: BoardState) -> Hint:
	return null
