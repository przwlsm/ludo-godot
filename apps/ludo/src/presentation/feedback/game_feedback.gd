class_name GameFeedback
extends Node
## Sound and vibration for everything that happens, so a move feels like a move.
## Honours the Sound and Vibration settings. Sounds are synthesised on a worker
## thread at start-up, so the first screen never waits for them.

const VOICES := 10

var _preferences: Preferences
var _sounds := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _rattle: AudioStreamPlayer
var _task := -1


func _init(preferences: Preferences) -> void:
	_preferences = preferences


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	_rattle = AudioStreamPlayer.new()
	add_child(_rattle)
	_task = WorkerThreadPool.add_task(func() -> void:
		var built := SoundBank.build_all()
		_on_built.call_deferred(built)
	)


func _on_built(built: Dictionary) -> void:
	_sounds = built
	_rattle.stream = built.get("dice_rattle")
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)


# ---------- named cues ----------

func tap() -> void:
	play("tap", -8.0)
	vibrate(8, 0.25)


func dice_grab() -> void:
	if _sound_on() and _rattle.stream != null and not _rattle.playing:
		_rattle.volume_db = -6.0
		_rattle.play()
	vibrate(14, 0.3)


func dice_release() -> void:
	_rattle.stop()


## One bounce of the dice on the board; `strength` is 0 to 1.
func dice_hit(strength: float) -> void:
	play("dice_hit", linear_to_db(clampf(strength, 0.15, 1.0)) - 1.0, randf_range(0.92, 1.1))
	vibrate(int(10 + 22 * strength), clampf(0.3 + 0.7 * strength, 0.0, 1.0))


## One hop of a coin. Pitch wanders a little, like real wood.
func step() -> void:
	play("step", -4.0, randf_range(0.94, 1.08))
	vibrate(9, 0.35)


func enter() -> void:
	play("enter", -3.0)
	vibrate(22, 0.55)


func capture() -> void:
	play("capture", 0.0)
	vibrate(70, 1.0)


func home() -> void:
	play("home", -2.0)
	vibrate(35, 0.7)


func six() -> void:
	play("six", -3.0)


func turn() -> void:
	play("turn", -7.0)


func whoosh() -> void:
	play("whoosh", -10.0, randf_range(0.95, 1.05))


func reward() -> void:
	play("reward", -3.0)
	vibrate(25, 0.6)


func win() -> void:
	play("win", -1.0)
	_pattern([45, 0, 70, 0, 120])


func lose() -> void:
	play("lose", -5.0)
	vibrate(40, 0.4)


# ---------- plumbing ----------

## A built sound, for scenes that play their own ambience; null until ready.
func stream(sound_name: String) -> AudioStream:
	return _sounds.get(sound_name)


func sound_on() -> bool:
	return _sound_on()


func play(sound_name: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not _sound_on() or not _sounds.has(sound_name):
		return
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = _sounds[sound_name]
	voice.volume_db = volume_db
	voice.pitch_scale = pitch
	voice.play()


func vibrate(ms: int, amplitude := -1.0) -> void:
	if _preferences.get_flag("haptics") and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms, amplitude)


## Buzz, pause, buzz: entries alternate vibration and silence, in milliseconds.
func _pattern(steps: Array) -> void:
	for i in steps.size():
		if i % 2 == 0 and steps[i] > 0:
			vibrate(steps[i], 0.9)
		await get_tree().create_timer(maxf(0.06, steps[i] / 1000.0)).timeout


func _sound_on() -> bool:
	return _preferences.get_flag("sound")
