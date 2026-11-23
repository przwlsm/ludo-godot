class_name MossFeedback
extends UiFeedback
## Mosswick's UiFeedback: sounds on the SoundBoard (when Sound is on), short
## buzzes on the phone (when Vibration is on), and the reduced-motion setting.

const MAX_BUZZ_MS := 400

var _preferences: Preferences
var _sounds: SoundBoard


func _init(preferences: Preferences, sounds: SoundBoard = null) -> void:
	_preferences = preferences
	_sounds = sounds


func on_tap() -> void:
	on_play("tap", -6.0, 1.0)
	on_vibrate(6, 0.3)


func on_reward() -> void:
	on_play("reward", -4.0, 1.0)
	on_vibrate(30, 0.5)


func on_win() -> void:
	on_play("solve", -2.0, 1.0)
	on_vibrate(70, 0.7)


func on_play(sound: String, volume_db: float, pitch: float) -> void:
	if _sounds != null:
		_sounds.play(sound, volume_db, pitch)


func on_vibrate(ms: int, amplitude: float) -> void:
	if _preferences.flag("haptics") and OS.has_feature("mobile"):
		Input.vibrate_handheld(clampi(ms, 1, MAX_BUZZ_MS), clampf(amplitude, -1.0, 1.0))


## The player's setting, or the phone's own "remove animations" setting.
func is_motion_reduced() -> bool:
	return _preferences.flag("reduced_motion") or DisplayServer.accessibility_should_reduce_animation()
