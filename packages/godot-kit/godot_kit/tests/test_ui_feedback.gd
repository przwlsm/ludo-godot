extends TestSuite


class Recorder:
	extends UiFeedback
	var calls: Array[String] = []

	func on_tap() -> void:
		calls.append("tap")

	func on_play(sound: String, _volume_db: float, _pitch: float) -> void:
		calls.append("play " + sound)

	func is_motion_reduced() -> bool:
		return true


func test_calls_reach_the_installed_sink() -> void:
	var recorder := Recorder.new()
	UiFeedback.use(recorder)
	UiFeedback.tap()
	UiFeedback.play("whoosh")
	expect_eq(recorder.calls, ["tap", "play whoosh"] as Array[String])
	expect_true(UiFeedback.reduced_motion())
	UiFeedback.use(UiFeedback.new())


func test_default_is_silent_with_motion_on() -> void:
	UiFeedback.use(UiFeedback.new())
	UiFeedback.tap()
	UiFeedback.vibrate(10)
	expect_false(UiFeedback.reduced_motion())
