class_name AchievementSync
extends RefCounted
## Port: mirrors unlocked achievements to a platform (Google Play Games). The
## game keeps its own list either way; this base class is the offline one
## and does nothing.


func is_available() -> bool:
	return false


## An achievement was unlocked in the game.
func unlock(_id: String) -> void:
	pass
