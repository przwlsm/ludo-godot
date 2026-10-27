class_name FixedClock
extends Clock
## A clock that shows whatever time it is given. For tests.

var unix: int


func _init(p_unix: int) -> void:
	unix = p_unix


func now_unix() -> int:
	return unix
