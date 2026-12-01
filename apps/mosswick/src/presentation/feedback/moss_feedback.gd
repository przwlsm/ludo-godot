class_name MossFeedback
extends UiFeedback
## Mosswick's UiFeedback: sounds on the SoundBoard (when Sound is on), a feel
## on the phone for each of them (when Vibration is on), and the
## reduced-motion setting.
##
## Every sound has its own feel, so the board is felt as well as heard: a
## panda lands with a heavy click, leaves tick, a rule break double-clicks,
## a solve plays a little rhythm. Vibration follows its own setting, so it
## still works with the sound off.

const T := Haptics.Kind.TICK
const C := Haptics.Kind.CLICK
const H := Haptics.Kind.HEAVY
const D := Haptics.Kind.DOUBLE

## Feel name (a sound's name, or a UiFeedback.haptic() name) -> [[delay_ms, kind], ...].
const FEELS := {
	"tap": [[0, C]],
	"panda": [[0, H]],
	"panda_off": [[0, C]],
	"leaf": [[0, T]],
	"leaf_off": [[0, T]],
	"oops": [[70, D]],  # after the click of the piece that broke the rule
	"hint": [[0, T], [110, C]],
	"sheet": [[0, T]],
	"stamp": [[0, H]],
	"star": [[0, C]],
	"count": [[0, T]],
	"reward": [[0, C], [120, H]],
	"solve": [[0, H], [150, C], [260, C], [370, C], [540, H]],
	"hello": [[0, C], [130, H]],
}
## Light feels that can come in bursts (taps, a drag laying leaves, a number
## counting up): each waits this long (ms) after the last feel of any kind,
## and after its own last time. Everything else always plays.
const LIGHT := {"tap": 40, "leaf": 30, "leaf_off": 30, "sheet": 60, "count": 75}
const MAX_BUZZ_MS := 400

var _preferences: Preferences
var _sounds: SoundBoard
var _last_ms := -100_000
var _last_by_feel := {}


func _init(preferences: Preferences, sounds: SoundBoard = null) -> void:
	_preferences = preferences
	_sounds = sounds


func on_tap() -> void:
	on_play("tap", -6.0, 1.0)


func on_reward() -> void:
	on_play("reward", -4.0, 1.0)


func on_win() -> void:
	on_play("solve", -2.0, 1.0)


func on_play(sound: String, volume_db: float, pitch: float) -> void:
	if _sounds != null:
		_sounds.play(sound, volume_db, pitch)
	on_haptic(sound)


func on_haptic(feel: String) -> void:
	var steps: Variant = FEELS.get(feel)
	if steps == null or not _preferences.flag("haptics"):
		return
	var now := Time.get_ticks_msec()
	if LIGHT.has(feel):
		var gap: int = LIGHT[feel]
		if now - _last_ms < gap or now - int(_last_by_feel.get(feel, -100_000)) < gap:
			return
	_last_ms = now
	_last_by_feel[feel] = now
	Haptics.pattern(steps)


func on_vibrate(ms: int, amplitude: float) -> void:
	if _preferences.flag("haptics"):
		Haptics.pulse(clampi(ms, 1, MAX_BUZZ_MS), amplitude)


## The player's setting, or the phone's own "remove animations" setting.
## The phone's answer is 1 (yes), 0 (no) or -1 (it can't tell, as on
## Android): only a clear yes counts, or every phone would sit still.
func is_motion_reduced() -> bool:
	return _preferences.flag("reduced_motion") or DisplayServer.accessibility_should_reduce_animation() == 1
