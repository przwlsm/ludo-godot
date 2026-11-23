class_name MusicLoop
extends Node
## One background track on a loop that follows a Music setting: it fades in
## when the setting is on, fades out and stops when it is off, and rests while
## the app is in the background. `set_level` makes it softer or louder (a
## quieter level during play, for instance).

const SILENT_DB := -60.0
const FADE := 0.9

var _track: String
var _is_on: Callable
var _level := -12.0
var _player: AudioStreamPlayer
var _tween: Tween


## `track` is a res:// path; `is_on() -> bool` reads the setting.
func _init(track: String, is_on: Callable, level_db := -12.0) -> void:
	_track = track
	_is_on = is_on
	_level = level_db


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.stream = load(_track) if ResourceLoader.exists(_track) else null
	_player.volume_db = SILENT_DB
	# The track is imported to loop; this keeps it going if an import forgets.
	_player.finished.connect(_player.play)
	add_child(_player)
	follow()


## Call when the setting changes.
func follow() -> void:
	if _player == null or _player.stream == null:
		return
	var on: bool = _is_on.call()
	if on and not _player.playing:
		_player.play()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", _level if on else SILENT_DB, FADE).set_trans(Tween.TRANS_SINE)
	if not on:
		_tween.tween_callback(_player.stop)


func set_level(level_db: float) -> void:
	if is_equal_approx(level_db, _level):
		return
	_level = level_db
	follow()


func _notification(what: int) -> void:
	if _player == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_player.stream_paused = true
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_player.stream_paused = false


func _exit_tree() -> void:
	if _tween != null:
		_tween.kill()
	if _player != null:
		_player.stop()
