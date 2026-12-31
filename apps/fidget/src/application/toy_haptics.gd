class_name ToyHaptics
extends RefCounted
## Port: bumps the player feels. This one does nothing.


## 0 the lightest tick, 1 the hardest knock.
func bump(_strength: float) -> void:
	pass


## False when the phone's own settings switch vibration off.
func allowed() -> bool:
	return true
