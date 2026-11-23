class_name MossFeedback
extends UiFeedback
## Mosswick's UiFeedback: short buzzes on the phone (when haptics are on) and
## the reduced-motion setting. Sounds come later (CC0 only).

const MAX_BUZZ_MS := 400

var _preferences: Preferences


func _init(preferences: Preferences) -> void:
	_preferences = preferences


func on_tap() -> void:
	on_vibrate(6, 0.3)


func on_reward() -> void:
	on_vibrate(30, 0.5)


func on_win() -> void:
	on_vibrate(70, 0.7)


func on_vibrate(ms: int, amplitude: float) -> void:
	if _preferences.flag("haptics") and OS.has_feature("mobile"):
		Input.vibrate_handheld(clampi(ms, 1, MAX_BUZZ_MS), clampf(amplitude, -1.0, 1.0))


## The player's setting, or the phone's own "remove animations" setting.
func is_motion_reduced() -> bool:
	return _preferences.flag("reduced_motion") or DisplayServer.accessibility_should_reduce_animation()
