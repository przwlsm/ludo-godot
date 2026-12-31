class_name PhoneHaptics
extends ToyHaptics
## Bumps with the phone's own tuned effects, when the player wants them.

var _settings: ToySettings
var _feel: Object


func _init(settings: ToySettings, feel: Object = null) -> void:
	_settings = settings
	_feel = feel


func bump(strength: float) -> void:
	if not _settings.vibration:
		return
	if strength < 0.25:
		Haptics.play(Haptics.Kind.TICK)
	elif strength < 0.65:
		Haptics.play(Haptics.Kind.CLICK)
	else:
		Haptics.play(Haptics.Kind.HEAVY)


func allowed() -> bool:
	return _feel == null or _feel.vibrationAllowed()
