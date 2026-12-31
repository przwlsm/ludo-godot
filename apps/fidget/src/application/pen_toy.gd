class_name PenToy
extends Toy
## A click pen: press, click, and the spring pushes back.

const BESIDE := 0.013  # m next to the pen where a thumb still counts
const PRESS_FROM := -0.012  # m: the upper part of the pen is for the thumb
const PUSH_LASTS := 0.15  # s a quick tap goes on, until the cam has slipped
const ONE_TAP := 0.035
const LIVELY_FOR := 1.0
const SHOW_EVERY := 1.7
const SHOW_HOLD := 0.35
const RATTLE_FROM := 14.0

var state := PenState.new()
var spec := PenSpec.new()
## The whole pen jumps a little with every click (m). For the picture.
var hop := 0.0

var _fingers := {}
var _tapped := 0.0  # s a tap still pushes though its finger is gone
var _full := 1.6
var _tap := 0.5
var _tock := 0.45
var _tock_note := 520.0
var _hop_speed := 0.0
var _since_press := 9.0
var _by_itself := false  # its own first click is heard, not felt
var _since_rattle := 1.0
var _time := 0.0


func reach() -> Vector2:
	return Vector2(0.022, spec.half_length + 0.002)


func reach_in_well() -> Vector2:
	return Vector2(0.046, spec.half_length * 0.90)


func dress(data: Dictionary, material: String) -> void:
	spec = PenSpec.from_dict(data, material)
	var feel := _part(data, "feel")
	_full = SafeRead.float_in(feel, "fullClick", _full, 0.1, 10.0)
	_tap = SafeRead.float_in(feel, "tap", _tap, 0.0, 1.0)
	_tock = SafeRead.float_in(feel, "tock", _tock, 0.0, 1.0)
	_tock_note = SafeRead.float_in(feel, "tockNote", _tock_note, 80.0, 3000.0)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_voice(ToyVoice.from_dict(_part(_part(_part(data, "materials"), material), "voice")))


func take_over(other: Toy) -> void:
	super(other)
	state = (other as PenToy).state.copy()


## Clicks once by itself, so its sound is known before it is touched.
func greet() -> void:
	_tapped = PUSH_LASTS
	_by_itself = true


func press(id: int, at: Vector2) -> bool:
	if absf(at.x) > spec.radius + BESIDE or at.y < PRESS_FROM or at.y > spec.half_length + BESIDE:
		return false
	_fingers[id] = true
	_by_itself = false
	_tapped = PUSH_LASTS
	_since_press = 0.0
	return true


func lift(id: int) -> void:
	_fingers.erase(id)


func let_go() -> void:
	_fingers.clear()
	_tapped = 0.0


func is_held() -> bool:
	return not _fingers.is_empty()


func is_resting() -> bool:
	return not is_held() and _tapped <= 0.0 and PenPhysics.is_calm(state, spec) and hop == 0.0


func is_lively() -> bool:
	return is_held() or _since_press < LIVELY_FOR


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	_time = fmod(_time + seconds, SHOW_EVERY)
	state = PenPhysics.step(state, _time > SHOW_EVERY - SHOW_HOLD, spec, seconds)
	_hop(seconds)


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	_since_press += seconds
	_since_rattle += seconds
	var pressed := is_held() or _tapped > 0.0
	_tapped = maxf(0.0, _tapped - seconds)
	state = PenPhysics.step(state, pressed, spec, seconds)
	for event: Array in state.events:
		_tell(event[0], clampf(event[1] / _full, 0.0, 1.0))
	if reading.jolt > RATTLE_FROM and _since_rattle > 0.08 and not is_held():
		_since_rattle = 0.0
		_sound.strike(minf(reading.jolt / 250.0, 0.14))
	_hop(seconds)
	_sound.follow(0.0, 1.0, 0.0, 1.0 if _hand_above(reading, seconds) else 0.0)


func _tell(what: PenState.Event, hard: float) -> void:
	match what:
		PenState.Event.TOOTH:
			_tapped = 0.0
			_sound.strike(0.30 + 0.25 * hard)
			_hop_speed -= 0.03
			_feel(0.8)
		PenState.Event.BOTTOM:
			_sound.pop(_tock * 0.5 * hard, 0.0, _tock_note * 0.7, 0.006)
		PenState.Event.REST:
			if hard > 0.04:
				_sound.strike(0.10 + 0.75 * hard)
				_sound.pop(_tock * hard, 0.0, _tock_note, 0.007)
				_hop_speed += 0.06 * hard
				_feel(1.0)


func _feel(share: float) -> void:
	if not _by_itself and _since_bump > ONE_TAP:
		_bump(_tap * share)


func _hop(seconds: float) -> void:
	var left := minf(seconds, 0.05)
	while left > 0.0:
		var dt := minf(left, 0.004)
		left -= dt
		_hop_speed += (-hop * 9000.0 - _hop_speed * 70.0) * dt
		hop += _hop_speed * dt
	if absf(hop) < 4e-6 and absf(_hop_speed) < 4e-4:
		hop = 0.0
		_hop_speed = 0.0
