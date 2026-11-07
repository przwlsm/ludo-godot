class_name RandomProvider
extends RefCounted
## Port for randomness. The rules never pick random numbers themselves:
## production wires a secure source, tests wire a fixed sequence.


## Returns an integer in [min_inclusive, max_inclusive].
func next_int(_min_inclusive: int, _max_inclusive: int) -> int:
	assert(false, "RandomProvider.next_int must be overridden")
	return _min_inclusive
