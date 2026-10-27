class_name HumanController
extends PlayerController
## A person on this phone. Rolls and choices arrive through GameSession.roll()
## and GameSession.choose() from the screen.


func is_human() -> bool:
	return true
