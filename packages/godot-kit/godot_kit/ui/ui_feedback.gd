class_name UiFeedback
extends RefCounted
## Port: how shared widgets give feedback (a tap sound, a short buzz) and ask
## whether motion should be reduced. Widgets call the static helpers below; a
## game's composition root installs its own subclass once with
## UiFeedback.use(...). Until then every call is silent and motion is on, so
## the widgets work in tests and in any game without setup.

static var _sink: UiFeedback


## Installs the game's implementation.
static func use(sink: UiFeedback) -> void:
	_sink = sink


static func tap() -> void:
	_current().on_tap()


## Something good was earned: a reward chime.
static func reward() -> void:
	_current().on_reward()


## A big moment: a purchase, a win.
static func win() -> void:
	_current().on_win()


static func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	_current().on_play(sound, volume_db, pitch)


static func vibrate(ms: int, amplitude := -1.0) -> void:
	_current().on_vibrate(ms, amplitude)


## A named feel ("stamp", "count"...): the game decides what each one is.
static func haptic(feel: String) -> void:
	_current().on_haptic(feel)


## True when the player asked for less animation.
static func reduced_motion() -> bool:
	return _current().is_motion_reduced()


static func _current() -> UiFeedback:
	if _sink == null:
		_sink = UiFeedback.new()
	return _sink


# ---------- override these ----------

func on_tap() -> void:
	pass


func on_reward() -> void:
	pass


func on_win() -> void:
	pass


func on_play(_sound: String, _volume_db: float, _pitch: float) -> void:
	pass


func on_vibrate(_ms: int, _amplitude: float) -> void:
	pass


func on_haptic(_feel: String) -> void:
	pass


func is_motion_reduced() -> bool:
	return false
