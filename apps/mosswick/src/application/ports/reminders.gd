class_name Reminders
extends RefCounted
## Port: local notifications on the phone (no server, no account). The
## composition root picks the adapter: an Android notifications plugin once
## one is added, and this base class (none) until then.


## True when this build can show notifications.
func available() -> bool:
	return false


## Shows `title` and `body` once a day at `hour`:`minute` local time,
## replacing any reminder already set under `id`.
func schedule_daily(_id: String, _hour: int, _minute: int, _title: String, _body: String) -> void:
	pass


func cancel(_id: String) -> void:
	pass
