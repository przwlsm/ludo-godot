class_name SoundBoard
extends Node
## Plays short named sounds on a small pool of voices, so quick taps overlap
## instead of cutting each other off. The sounds are built on a worker thread
## when the board enters the tree (synthesis takes a moment on a slow phone);
## until they are ready, play() is silent. `enabled` says whether sound is on.

const VOICES := 8
## The same sound no more often than this (a drag over many tiles stays soft).
const MIN_GAP_MS := 45

var enabled := Callable()

var _build: Callable
var _sounds := {}
var _voices: Array[AudioStreamPlayer] = []
var _next := 0
var _last_played := {}
var _task := -1


## `build` returns {name: AudioStream}; it runs off the main thread, so it must
## not touch nodes.
func _init(build: Callable, p_enabled := Callable()) -> void:
	_build = build
	enabled = p_enabled


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	var build := _build
	_task = WorkerThreadPool.add_task(func() -> void:
		var built: Dictionary = build.call()
		_on_built.call_deferred(built))


func _on_built(built: Dictionary) -> void:
	_sounds = built
	_finish_task()


func _exit_tree() -> void:
	_finish_task()


func _finish_task() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


func is_ready() -> bool:
	return not _sounds.is_empty()


func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not is_inside_tree() or (enabled.is_valid() and not enabled.call()):
		return
	var stream: AudioStream = _sounds.get(sound)
	if stream == null:
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_played.get(sound, -100000)) < MIN_GAP_MS:
		return
	_last_played[sound] = now
	var voice := _voices[_next]
	_next = (_next + 1) % _voices.size()
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = clampf(pitch, 0.25, 4.0)
	voice.play()
