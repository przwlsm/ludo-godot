class_name Clock
extends RefCounted
## Port: the current time. Seasons and the daily bonus read it through here so
## tests can fix the date.


## Seconds since 1970-01-01 UTC.
func now_unix() -> int:
	assert(false, "Clock.now_unix must be overridden")
	return 0
