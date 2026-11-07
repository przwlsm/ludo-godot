class_name AppUiFeedback
extends UiFeedback
## Adapter: plugs the shared widgets' UiFeedback port into this game's sounds,
## vibration and the Reduced motion setting.

var _feedback: GameFeedback
var _preferences: Preferences


func _init(feedback: GameFeedback, preferences: Preferences) -> void:
	_feedback = feedback
	_preferences = preferences


func on_tap() -> void:
	_feedback.tap()


func on_reward() -> void:
	_feedback.reward()


func on_win() -> void:
	_feedback.win()


func on_play(sound: String, volume_db: float, pitch: float) -> void:
	_feedback.play(sound, volume_db, pitch)


func on_vibrate(ms: int, amplitude: float) -> void:
	_feedback.vibrate(ms, amplitude)


func is_motion_reduced() -> bool:
	return _preferences.get_flag("reduced_motion")
