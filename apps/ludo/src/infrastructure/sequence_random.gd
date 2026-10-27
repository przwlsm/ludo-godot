class_name SequenceRandom
extends RandomProvider
## Returns the given values in order, repeating from the start. For tests and replays.

var _values: Array[int]
var _index := 0


func _init(values: Array[int]) -> void:
	_values = values


func next_int(min_inclusive: int, max_inclusive: int) -> int:
	var value := _values[_index % _values.size()]
	_index += 1
	return clampi(value, min_inclusive, max_inclusive)
