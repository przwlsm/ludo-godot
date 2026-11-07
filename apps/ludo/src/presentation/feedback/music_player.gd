class_name MusicPlayer
extends Node
## The background music: one light, cheerful piano loop (CC0, see
## assets/audio/music/CREDITS.md), soft on the menus and softer still during
## a match so it never covers the dice. Follows the Music setting, fading in
## and out, and rests while the app is in the background.

const TRACK := "res://assets/audio/music/happy_clappy_loop.wav"
const MENU_DB := -12.0
const MATCH_DB := -21.0
const SILENT_DB := -60.0
const FADE := 0.9

var _preferences: Preferences
var _player: AudioStreamPlayer
var _level := MENU_DB
var _tween: Tween


func _init(preferences: Preferences) -> void:
	_preferences = preferences


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.stream = load(TRACK)
	_player.volume_db = SILENT_DB
	# The track is imported to loop; this keeps it going if a build forgets.
	_player.finished.connect(_player.play)
	add_child(_player)
	_preferences.changed.connect(_follow)
	_follow()


## Matches the music to the screen: softer during a match.
func follow_screen(screen_name: String) -> void:
	_level = MATCH_DB if screen_name == "game" else MENU_DB
	_follow()


func _follow() -> void:
	var on := _preferences.get_flag("music")
	if on and not _player.playing:
		_player.play()
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", _level if on else SILENT_DB, FADE).set_trans(Tween.TRANS_SINE)
	if not on:
		_tween.tween_callback(_player.stop)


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
	_player.stop()
	_player.stream = null
