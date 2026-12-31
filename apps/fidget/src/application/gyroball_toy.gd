class_name GyroballToy
extends Toy
## A gyro ball: swipe it to start the wheel, then circle your wrist. The faster
## it turns, the higher it hums and the brighter it glows.

enum Metal { STARTS, LAMP }

const METALS: Array[String] = ["starts", "lamp"]
const LOOKS_DOWN := 1.26  # rad from level
const RADIUS := 0.033
const OPENING := 0.0185
const FIRM_TURN := 2.6  # rad/s of tilting that counts as a firm wrist
const FIRM_PUSH := 5.0  # m/s2 of swinging, for hands that circle without tilting
const NOISE := 0.10  # what the sensors say anyway
const ROUND := 0.004  # m from the middle where a finger still goes round
const SWIPES := 0.10  # m/s
const RESTS := 0.35  # s a finger lies still before it brakes
const NOTES := 14
const TURNS_FAST := 120.0  # turns a second of a loud one
const BODY_NOTE := 730.0  # Hz the shell sings with, whatever the speed
const SPEAKS_AFTER := 1.2  # s a hint waits
const SHOW_SPEED := 330.0

var state := GyroballState.new()
var spec := GyroballSpec.new()
## For the picture: how brightly each lamp burns, and all of them together.
var lamps := PackedFloat32Array()
var glow := 0.0

var _wrist := CirclingSense.new()
var _swings := CirclingSense.new()
var _finger := -1
var _at := Vector2.ZERO
var _seen := Vector2.ZERO
var _round := 0.0  # circles a second of the finger
var _still := 0.0
var _hum := 0.3
var _rush := 0.5
var _loud := 0.5
var _tap := 0.4
var _swipe := 9.0
var _greet := 230.0
var _lit := 0
var _by_itself := false
var _slow_for := 0.0
var _learned := false


func _init(sensor: MotionSensor, sound: ToySound, haptics: ToyHaptics) -> void:
	super(sensor, sound, haptics)
	lamps.resize(GyroballSpec.LAMPS)


func reach() -> Vector2:
	return Vector2(0.040, 0.040)


func reach_in_well() -> Vector2:
	return Vector2(0.041, 0.041)


func dress(data: Dictionary, material: String) -> void:
	spec = GyroballSpec.from_dict(data, material)
	var feel := _part(data, "feel")
	_hum = SafeRead.float_in(feel, "hum", _hum, 0.0, 1.0)
	_rush = SafeRead.float_in(feel, "rush", _rush, 0.0, 1.0)
	_loud = SafeRead.float_in(feel, "loud", _loud, 0.0, 1.0)
	_tap = SafeRead.float_in(feel, "tap", _tap, 0.0, 1.0)
	_swipe = SafeRead.float_in(feel, "swipe", _swipe, 1.0, 50.0)
	_greet = SafeRead.float_in(feel, "greet", _greet, 0.0, 1000.0)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_voice(ToyVoice.from_dict(_part(data, "voice")))
	for i in METALS.size():
		_sound.set_metal(i, MetalSound.from_dict(_part(_part(data, "metals"), METALS[i]), 1.0))


func take_over(other: Toy) -> void:
	super(other)
	state = (other as GyroballToy).state.copy()
	state.spin = minf(state.spin, _greet)


## Somebody has just started it.
func greet() -> void:
	_by_itself = true
	state = GyroballPhysics.with_push(state, _greet, spec)
	_lit = floori(spec.lamps_at(state.spin))


func press(id: int, at: Vector2) -> bool:
	if _finger >= 0 or at.length() > RADIUS * 1.15:
		return false
	_finger = id
	_at = at
	_seen = at
	_still = 0.0
	_round = 0.0
	_by_itself = false
	return true


func move(id: int, to: Vector2) -> void:
	if id == _finger:
		_at = to


func lift(id: int) -> void:
	if id == _finger:
		_finger = -1
		_round = 0.0


func let_go() -> void:
	lift(_finger)


func is_held() -> bool:
	return _finger >= 0


func is_resting() -> bool:
	return not is_held() and state.spin < 0.5


func is_lively() -> bool:
	return is_held() or state.driven


func advice() -> String:
	if _slow_for < SPEAKS_AFTER:
		return ""
	if state.spin < spec.first_lamp * 0.7:
		return "Swipe the ball to start it"
	return "" if _learned else "Now circle your wrist"


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	state = state.copy()
	state.spin = SHOW_SPEED
	state.ring_angle = fposmod(state.ring_angle + 0.8 * seconds, TAU)
	state.wheel_angle = fposmod(state.wheel_angle + state.spin * seconds, TAU)
	_light(seconds)


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	_wrist.feel(_past_noise(Vector2(reading.turn.x, reading.turn.y) / maxf(seconds, 0.001) / FIRM_TURN), seconds)
	_swings.feel(_past_noise(Vector2(reading.push.x, reading.push.y) / FIRM_PUSH), seconds)
	var hand := _wrist if _wrist.effort * absf(_wrist.circling) >= _swings.effort * absf(_swings.circling) else _swings
	var circling := hand.circling
	var effort := hand.effort
	var braked := false
	if is_held():
		_feel_finger(seconds)
		braked = _still > RESTS and _at.length() < OPENING
		if absf(_round) > absf(circling) * effort:
			circling = _round
			effort = minf(absf(_round), 1.0)
	state = GyroballPhysics.step(state, circling, effort, braked, spec, seconds)
	_learned = _learned or (state.driven and state.spin > spec.first_lamp + spec.next_lamp * 3.0)
	_slow_for = 0.0 if state.driven or is_held() else _slow_for + seconds
	_light(seconds)
	_tell_lamps()
	_sing(reading, seconds, braked)


static func _past_noise(push: Vector2) -> Vector2:
	return push if push.length() > NOISE else Vector2.ZERO


## A finger can start the wheel with a swipe, go round like a wrist, or rest on it.
func _feel_finger(seconds: float) -> void:
	var way := _at - _seen
	var speed := way.length() / maxf(seconds, 0.001)
	var now := 0.0
	if _at.length() > ROUND and _seen.length() > ROUND:
		now = _seen.angle_to(_at) / TAU / maxf(seconds, 0.001)
	_round = lerpf(_round, clampf(now, -8.0, 8.0), 1.0 - exp(-seconds / 0.15))
	_still = _still + seconds if speed < 0.01 else 0.0
	# The swipe draws the wheel along; a real one is started with a cord.
	var pulls := speed / RADIUS * _swipe
	if speed > SWIPES and pulls > state.spin and state.spin < spec.first_lamp * 2.4:
		if state.spin < spec.first_lamp * 0.5:
			_sound.clank(Metal.STARTS, _loud * 0.6, 0.0)
			if _since_bump > 0.2:
				_bump(_tap)
		state = GyroballPhysics.with_push(state, minf(pulls, spec.first_lamp * 2.4), spec)
	_seen = _at


func _light(seconds: float) -> void:
	var burn := spec.lamps_at(state.spin)
	var sum := 0.0
	for i in lamps.size():
		var goal := clampf(burn - i, 0.0, 1.0)
		lamps[i] = lerpf(lamps[i], goal, 1.0 - exp(-seconds * 12.0))
		sum += lamps[i]
	glow = sum / lamps.size()


## Each new lamp is told by a soft chime and one light tap.
func _tell_lamps() -> void:
	var now := floori(spec.lamps_at(state.spin) + 0.001)
	if now > _lit:
		_lit = now
		if not _by_itself:
			_sound.clank_at(Metal.LAMP, _loud * 0.22, 0.0, 0.0, pow(2.0, [0, 2, 4, 7, 9, 12, 14][clampi(now - 1, 0, 6)] / 12.0))
			if _since_bump > 0.12:
				_bump(_tap * 0.6)
	elif spec.lamps_at(state.spin) < _lit - 0.5:
		_lit = now


## The wheel's note and its multiples; the shell sings loudest near its own note, so
## the hum climbs through it as the wheel speeds up. Round it goes from ear to ear.
func _sing(reading: MotionReading, seconds: float, braked: bool) -> void:
	var tones := PackedFloat32Array()
	var turns := state.spin / TAU
	var share := minf(turns / TURNS_FAST, 1.3)
	if turns > 4.0:
		var side := cos(state.ring_angle) * 0.35 * minf(absf(state.ring_speed) / 6.0, 1.0)
		var strain := 1.25 if state.driven else 1.0
		for i in NOTES:
			var hertz := turns * (i + 1)
			var off := log(hertz / BODY_NOTE) / 0.34
			var level := db_to_linear(-19.0 - i * 1.1) + 0.42 * exp(-off * off)
			level *= _hum * 0.30 * pow(share, 1.2) * strain * smoothstep(20.0, 60.0, hertz)
			tones.append_array([hertz, level * (1.0 - side), level * (1.0 + side)])
	_sound.tones(tones)
	var hush := 1.0 if _hand_above(reading, seconds) else 0.0
	_sound.follow((30.0 + 75.0 * share) * _rush * smoothstep(2.0, 20.0, turns), 1.0 + (0.8 if state.driven else 0.0), 0.8 * minf(share * 3.0, 1.0) if braked else 0.0, hush)
