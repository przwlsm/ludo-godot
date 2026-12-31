class_name BowlToy
extends Toy
## A singing bowl with water in it: tap to strike it, circle the rim to make it
## sing, rest a finger on it to quiet it.

const RIM_FROM := 0.62  # of the radius: a finger here holds the mallet to the rim
const RIM_TO := 1.75
const LISTENS := 0.014  # s to feel how hard the tap was
const STAYS := 0.28  # s a finger lies still before it quiets the bowl
const MOVES := 0.35  # rad/s: slower is lying still
const SHOW_ROUND := 5.2  # s for one turn on the home page
const LEFT_EAR := 1.7  # rad round the bowl
const RIGHT_EAR := 0.9
const SWELLS := 0.54  # how much the song swells as the lobes pass an ear: 7 dB
const SETTLES := 5.0  # 1/s between ringing by itself and singing with the mallet
const TWICE := 0.018  # the note an octave up, about 35 dB under the lowest
const TWICE_SMALL := 0.16  # on a phone's speaker, which can hardly play a low note
const LOW := 300.0  # Hz
const TELL_AFTER := 0.5  # s of rushing before it is mentioned

var state := BowlState.new()
var spec := BowlSpec.new()
## For the picture: where the mallet is (rad), how much it shows, the ripples' time.
var mallet := 0.0
var mallet_seen := 0.0
var time := 0.0

var _fingers := {}  # touch id -> Finger
var _loud := 0.2
var _hiss := 0.07
var _tap := 0.45
var _speed := 0.0
var _strike_in := -1.0
var _strike_at := 0.0
var _strike_hard := 0.0
var _strike_least := 0.0
var _jolt := 0.0
var _rushed := 0.0
var _twice := TWICE
var _led := 0.0  # 1 while the mallet leads the note


class Finger:
	var at := Vector2.ZERO
	var angle := 0.0
	var still := 0.0


func reach() -> Vector2:
	return Vector2.ONE * spec.shown * 1.36


func reach_in_well() -> Vector2:
	return Vector2.ONE * spec.shown * 1.34


func dress(data: Dictionary, material: String) -> void:
	spec = BowlSpec.from_dict(data, material)
	var feel := _part(data, "feel")
	_loud = SafeRead.float_in(feel, "loud", _loud, 0.0, 0.5)
	_hiss = SafeRead.float_in(feel, "hiss", _hiss, 0.0, 1.0)
	_tap = SafeRead.float_in(feel, "tap", _tap, 0.0, 1.0)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_voice(ToyVoice.from_dict(_part(data, "voice")))


func take_over(other: Toy) -> void:
	super(other)
	var bowl := other as BowlToy
	mallet = bowl.mallet
	mallet_seen = bowl.mallet_seen
	time = bowl.time


## One soft strike, so its voice is known at once.
func greet() -> void:
	state = BowlPhysics.strike(BowlState.new(), 0.9, 0.35, spec)


func press(id: int, at: Vector2) -> bool:
	if at.length() > spec.shown * RIM_TO:
		return false
	var finger := Finger.new()
	finger.at = at
	finger.angle = at.angle()
	_fingers[id] = finger
	_strike_in = LISTENS
	_twice = TWICE_SMALL if spec.hertz[0] < LOW and _sound.output() == ToySound.Output.SPEAKER else TWICE
	_strike_at = finger.angle
	_jolt = 0.0
	# Laid gently on a bowl that rings already, it only touches it.
	_strike_least = 0.05 if state.strength(0) > 0.05 else 0.35
	_strike_hard = 0.5 if at.length() > spec.shown * 0.5 else 0.3
	if _fingers.size() == 1:
		mallet = finger.angle
		_speed = 0.0
	return true


func move(id: int, to: Vector2) -> void:
	var finger: Finger = _fingers.get(id)
	if finger != null:
		finger.at = to


func lift(id: int) -> void:
	_fingers.erase(id)


func let_go() -> void:
	_fingers.clear()


func is_held() -> bool:
	return not _fingers.is_empty()


func is_resting() -> bool:
	return not is_held() and state.is_still() and mallet_seen < 0.01


func advice() -> String:
	return "Slower. Let it grow" if _rushed > TELL_AFTER else ""


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	time += seconds
	mallet = wrapf(mallet + TAU / SHOW_ROUND * seconds, -PI, PI)
	mallet_seen = move_toward(mallet_seen, 1.0, seconds * 2.0)
	state = BowlPhysics.step(state, true, mallet, TAU / SHOW_ROUND * spec.radius * 3.0, false, spec, seconds)


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	time += seconds
	_strike_soon(reading, seconds)
	var rubbing := false
	var stopped := false
	for id: int in _fingers:
		var finger: Finger = _fingers[id]
		var out := finger.at.length() / spec.shown
		var turned := 0.0
		if out > RIM_FROM * 0.7:
			turned = wrapf(finger.at.angle() - finger.angle, -PI, PI)
			finger.angle = finger.at.angle()
		finger.still = finger.still + seconds if absf(turned) < MOVES * seconds else 0.0
		if finger.still > STAYS:
			stopped = true
		elif not rubbing and out > RIM_FROM and out < RIM_TO:
			rubbing = true
			_speed = lerpf(_speed, turned / maxf(seconds, 0.001), 1.0 - exp(-seconds * 14.0))
			mallet = finger.angle
	if not rubbing:
		_speed = 0.0
	mallet_seen = move_toward(mallet_seen, 1.0 if is_held() else 0.0, seconds * (12.0 if is_held() else 3.0))
	var along := absf(_speed) * spec.radius
	_led = lerpf(_led, spec.sings_at(along) if rubbing else 0.0, 1.0 - exp(-seconds * SETTLES))
	state = BowlPhysics.step(state, rubbing, mallet, along, stopped, spec, seconds)
	_rushed = minf(_rushed + seconds, 2.0) if along > spec.chatters else maxf(_rushed - seconds * 0.6, 0.0)
	if state.knocks > 0:
		state = BowlPhysics.strike(state, mallet, 0.05 + 0.04 * randf(), spec)
		_sound.strike(0.12, cos(mallet) * 0.6)
	_sing()
	var hiss := _hiss * clampf(along / 0.4, 0.0, 1.0) if rubbing else 0.0
	_sound.follow(0.0, 1.0, hiss, 1.0 if _hand_above(reading, seconds) else 0.0)


## The phone feels how hard it was tapped, a moment after the finger lands.
func _strike_soon(reading: MotionReading, seconds: float) -> void:
	if _strike_in < 0.0:
		return
	_jolt = maxf(_jolt, reading.jolt)
	_strike_in -= seconds
	if _strike_in > 0.0:
		return
	_strike_in = -1.0
	var hard := _strike_hard * (_strike_least + 1.25 * smoothstep(0.3, 5.0, _jolt))
	state = BowlPhysics.strike(state, _strike_at, hard, spec)
	_sound.strike(hard * 0.45, cos(_strike_at) * 0.6)
	if hard > 0.1:
		_bump(_tap * clampf(hard * 1.4, 0.4, 1.0))


## What each ear hears. A bowl left alone sounds each note as its pair, one half
## nearer to each ear, so it beats slowly. One led by a mallet sings a single
## note that swells as its lobes pass each ear.
func _sing() -> void:
	var tones := PackedFloat32Array()
	for i in BowlSpec.NOTES:
		var lobes := i + 2
		var led := _led if i == 0 else 0.0
		var one := absf(state.level[i * 2]) * _loud * (1.0 - led)
		var other := absf(state.level[i * 2 + 1]) * _loud * (1.0 - led)
		var song := state.strength(i) * _loud * led
		var left := one * _heard(cos(lobes * LEFT_EAR)) + song * _swell(LEFT_EAR)
		var right := one * _heard(cos(lobes * RIGHT_EAR)) + song * _swell(RIGHT_EAR)
		tones.append_array([spec.hertz[i], left, right])
		tones.append_array([spec.hertz[i] + spec.split * (1.0 + 0.9 * i), other * _heard(sin(lobes * LEFT_EAR)), other * _heard(sin(lobes * RIGHT_EAR))])
	# A strong swing also sounds twice as high.
	var much := state.strength(0)
	var twice := much * much * _twice * _loud
	tones.append_array([spec.hertz[0] * 2.0, twice, twice])
	_sound.tones(tones)


## No place in the room is quite silent.
static func _heard(share: float) -> float:
	return 0.4 + 0.6 * absf(share)


func _swell(ear: float) -> float:
	return 1.0 - SWELLS * (1.0 - cos(4.0 * (ear - state.points()))) * 0.5
