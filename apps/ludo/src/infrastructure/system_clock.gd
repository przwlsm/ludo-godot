class_name SystemClock
extends Clock
## The phone's clock.


func now_unix() -> int:
	return int(Time.get_unix_time_from_system())
