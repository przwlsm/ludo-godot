class_name LockToy
extends Toy
## A combination lock: its tag says the three numbers, the dial finds them, and
## the shackle springs out. Shut it and it has new ones.

enum Metal { TICK, TAKES, OPENS, SHUTS }

const METALS: Array[String] = ["tick", "takes", "opens", "shuts"]
const NEAR := 0.004  # m round the lock where a finger still counts
const LEAST_ARM := 0.004  # m from the middle where a finger can turn it
const A_TAP := 0.28  # s, and how far its finger may slip (m)
const TAP_SLIPS := 0.003
const PUSHED := 0.006  # m past the end: enough to beat the spring
const TICKS_APART := 0.028  # s
const BUMPS_APART := 0.09
const LOOKS_AT := Vector2(0.0, 0.006)
const SHOW_TURN := 0.55  # rad/s on the home page

const TO_FIRST := "Right, twice round, to %d"
const TO_SECOND := "Left, once past it, to %d"
const TO_THIRD := "Right to %d"
const PULL := "Pull it open"

var state := LockState.new()
var spec := LockSpec.new()
## For the picture: how brightly each number on the tag shows it is right.
var found := PackedFloat32Array([0.0, 0.0, 0.0])

var _dial_finger := -1
var _last := Vector2.ZERO
var _turned := 0.0
var _shackle_finger := -1
var _from := 0.0
var _pull := NAN
var _taps := {}
var _tug := 0.0  # s a tap still pulls or pushes
var _since_tick := 1.0
var _loud := 0.55
var _tap := 0.55
var _ticks := 0.12
var _by_itself := false  # its own first turn is heard, not felt


func _init(sensor: MotionSensor, sound: ToySound, haptics: ToyHaptics) -> void:
	super(sensor, sound, haptics)
	_new_code()


func reach() -> Vector2:
	return Vector2(0.027, 0.053)


func reach_in_well() -> Vector2:
	return Vector2(0.050, 0.050)


func dress(data: Dictionary, material: String) -> void:
	spec = LockSpec.from_dict(data)
	var feel := _part(data, "feel")
	_loud = SafeRead.float_in(feel, "loud", _loud, 0.0, 1.0)
	_tap = SafeRead.float_in(feel, "tap", _tap, 0.0, 1.0)
	_ticks = SafeRead.float_in(feel, "ticks", _ticks, 0.0, 1.0)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_voice(ToyVoice.from_dict(_part(data, "voice")))
	var pitch := SafeRead.float_in(_part(_part(data, "materials"), material), "pitch", 1.0, 0.3, 2.0)
	for i in METALS.size():
		_sound.set_metal(i, MetalSound.from_dict(_part(_part(data, "metals"), METALS[i]), pitch))


func take_over(other: Toy) -> void:
	super(other)
	var lock := other as LockToy
	state = lock.state.copy()
	state.speed = 0.0
	found = lock.found


## The dial spins a little by itself and ticks to a stop.
func greet() -> void:
	_by_itself = true
	state.speed = -11.0


func press(id: int, at: Vector2) -> bool:
	_by_itself = false
	var spot := at + LOOKS_AT
	if spot.length() < LockSpec.BODY + 0.001:
		_dial_finger = id
		_last = spot
		_turned = 0.0
		state.speed = 0.0
	elif absf(spot.x) < LockSpec.LEG + 0.0035 + NEAR and spot.y > 0.0 and spot.y < LockSpec.SHACKLE_TOP + state.out + NEAR:
		_shackle_finger = id
		_from = spot.y - state.out
		_pull = state.out
	else:
		return false
	_tug = 0.0
	_taps[id] = [0.0, spot]
	return true


func move(id: int, to: Vector2) -> void:
	if not _taps.has(id):
		return
	var spot := to + LOOKS_AT
	if id == _dial_finger:
		if spot.length() > LEAST_ARM and _last.length() > LEAST_ARM:
			_turned += wrapf(spot.angle() - _last.angle(), -PI, PI)
		_last = spot
	elif id == _shackle_finger:
		_pull = clampf(spot.y - _from, -PUSHED, spec.travel + 0.002)
	if spot.distance_to(_taps[id][1]) > TAP_SLIPS:
		_taps[id][0] = 9.0


func lift(id: int) -> void:
	if not _taps.has(id):
		return
	var tapped: bool = _taps[id][0] < A_TAP
	_taps.erase(id)
	if id == _dial_finger:
		_dial_finger = -1
	elif id == _shackle_finger:
		_shackle_finger = -1
		_pull = NAN
		if tapped:
			_tug = 0.12


func let_go() -> void:
	_taps.clear()
	_dial_finger = -1
	_shackle_finger = -1
	_pull = NAN


func is_held() -> bool:
	return not _taps.is_empty()


func is_resting() -> bool:
	return not is_held() and state.speed == 0.0 and _tug <= 0.0 and (state.out == 0.0 or state.out == spec.travel)


func is_lively() -> bool:
	return is_held() or absf(state.speed) > 1.0


## Walks the player through it; the tag says the same.
func advice() -> String:
	if state.open:
		return ""
	match state.right:
		3: return PULL
		2: return TO_THIRD % state.code[2]
		1: return TO_SECOND % state.code[1]
	return TO_FIRST % state.code[0]


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	state = LockPhysics.step(state, -SHOW_TURN * seconds, NAN, spec, seconds)
	state.right = 0


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	_since_tick += seconds
	for id: int in _taps:
		_taps[id][0] += seconds
	var pull := _pull
	if _tug > 0.0:
		_tug -= seconds
		pull = -PUSHED if state.open else spec.travel
	var was_open := state.open
	state = LockPhysics.step(state, _turned if _dial_finger >= 0 else NAN, pull, spec, seconds)
	_turned = 0.0
	if not was_open and state.open:
		_tug = 0.0
	for event: Array in state.events:
		_tell(event[0], event[1])
	for i in 3:
		found[i] = move_toward(found[i], 1.0 if state.right > i or state.open else 0.0, seconds * 5.0)
	_sound.follow(0.0, 1.0, 0.0, 1.0 if _hand_above(reading, seconds) else 0.0)


func _tell(what: LockState.Event, hard: float) -> void:
	match what:
		LockState.Event.MARK:
			if _since_tick > TICKS_APART:
				_since_tick = 0.0
				_sound.clank(Metal.TICK, _ticks * clampf(0.5 + hard / 12.0, 0.5, 1.2))
		LockState.Event.TAKES:
			_sound.clank(Metal.TAKES, _loud * clampf(0.12 + hard / 60.0, 0.12, 0.4))
			_feel(0.5)
		LockState.Event.GATE:
			_sound.clank(Metal.TAKES, _loud * 0.55)
			_feel(0.9)
		LockState.Event.HELD:
			_sound.clank(Metal.TAKES, _loud * 0.35)
			_feel(0.6)
		LockState.Event.OPENED:
			_sound.clank(Metal.OPENS, _loud * clampf(0.3 + hard, 0.3, 1.0))
			_feel(1.0)
		LockState.Event.SHUT:
			_sound.clank(Metal.SHUTS, _loud * clampf(0.35 + hard, 0.35, 1.0))
			_since_bump = 1.0
			_feel(1.0)
			_tug = 0.0
			_new_code()


func _feel(share: float) -> void:
	if _since_bump > BUMPS_APART and not _by_itself:
		_bump(_tap * share)


func _new_code() -> void:
	state.code = LockPhysics.code_from(randf(), randf(), randf())
	state.right = 0
