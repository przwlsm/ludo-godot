class_name SpinnerToy
extends Toy
## The fidget spinner in the player's hand.

const ARM := TAU / 3.0
const IDLE_SPIN := 1.1

var state := SpinnerState.new()
var spec := SpinnerSpec.new()
var feel := SpinnerFeel.new()
## The bearing's balls go round slower than the arms.
var cage := 0.0

var _fingers := {}  # touch id -> FingerTrack
var _arm_turn := 0.0
var _kicked := false


func reach() -> Vector2:
	return Vector2.ONE * spec.arm_reach


## Another material: it keeps turning.
func dress(data: Dictionary, material: String) -> void:
	spec = SpinnerSpec.from_dict(data, material)
	feel = SpinnerFeel.from_dict(_part(data, "feel"))
	dark_below = feel.dark_below
	_sound.set_voice(ToyVoice.from_dict(_part(_part(_part(data, "materials"), material), "voice")))


func take_over(other: Toy) -> void:
	super(other)
	state = (other as SpinnerToy).state.copy()
	cage = (other as SpinnerToy).cage


func greet() -> void:
	state.spin = 11.0


func press(id: int, at: Vector2) -> bool:
	var part := SpinnerInput.part_at(at, spec)
	if part == SpinnerInput.Finger.NONE:
		return false
	_fingers[id] = FingerTrack.new(at)
	_kicked = false
	if part == SpinnerInput.Finger.CAP:
		_knock(0.12, 0.2)
	else:
		var hit := clampf(absf(state.seen_spin) / feel.full_grab, 0.0, 1.0)
		_knock(0.12 + 0.6 * hit, 0.2 + 0.8 * hit)
	return true


func move(id: int, to: Vector2) -> void:
	var finger: FingerTrack = _fingers.get(id)
	if finger != null:
		finger.move(to)


func lift(id: int) -> void:
	var finger: FingerTrack = _fingers.get(id)
	if finger != null:
		finger.lifted = true


func let_go() -> void:
	_fingers.clear()


func is_held() -> bool:
	return not _fingers.is_empty()


func is_resting() -> bool:
	return not is_held() and absf(state.seen_spin) < 0.05 and state.wobble.length() < 0.001


func is_lively() -> bool:
	return is_held() or absf(state.seen_spin) > 14.0


func cap_held() -> bool:
	return _fingers.values().any(func(f: FingerTrack) -> bool: return SpinnerInput.part_at(f.at, spec) == SpinnerInput.Finger.CAP)


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	state.spin = lerpf(state.spin, IDLE_SPIN if state.spin >= 0.0 else -IDLE_SPIN, 1.0 - exp(-seconds * 0.7))
	state.wobble = Vector2.ZERO
	state.seen_spin = state.spin
	state.angle = fposmod(state.angle + state.spin * seconds, TAU)
	cage = fposmod(cage + state.spin * 0.6 * seconds, TAU)


func _play(reading: MotionReading, seconds: float) -> void:
	var input := _input(reading, seconds)
	var before := state.seen_spin
	state = SpinnerPhysics.step(state, input, spec, seconds)
	cage = fposmod(cage + (before + state.seen_spin) * 0.5 * 0.6 * seconds, TAU)
	_see_room(reading, seconds)
	_kick(input, before)
	_tick(seconds)
	_rattle(reading)
	var rub := 0.0
	if input.finger == SpinnerInput.Finger.ARMS:
		rub = clampf(absf(state.seen_spin - input.finger_spin) / 80.0, 0.0, 0.8)
	elif input.finger == SpinnerInput.Finger.CAP:
		rub = clampf(absf(state.seen_spin) / 300.0, 0.0, 0.3)
	_sound.follow(state.seen_spin, input.bearing_load, rub, 1.0 if input.hand_over else 0.0)
	for id: int in _fingers.keys():
		if _fingers[id].lifted:
			_fingers.erase(id)


func _input(reading: MotionReading, seconds: float) -> SpinnerInput:
	var input := SpinnerInput.new()
	input.turn = reading.turn
	input.bearing_load = clampf((reading.gravity + reading.push).length() / 9.81, 0.0, 6.0)
	input.shove = Vector2(reading.push.x, reading.push.y).limit_length(40.0)
	input.hand_over = _hand_above(reading, seconds)
	# Holding the cap with one finger and flicking with another: the flick counts.
	for finger: FingerTrack in _fingers.values():
		finger.settle(seconds)
		var part := SpinnerInput.part_at(finger.at, spec)
		if part == SpinnerInput.Finger.ARMS or (part == SpinnerInput.Finger.CAP and input.finger == SpinnerInput.Finger.NONE):
			input.finger = part
			input.finger_spin = finger.spin
	return input


## One kick as the arm takes off under the finger.
func _kick(input: SpinnerInput, before: float) -> void:
	if _kicked or input.finger != SpinnerInput.Finger.ARMS:
		return
	if absf(state.seen_spin) - absf(before) > 3.0 and absf(input.finger_spin) > 8.0:
		_kicked = true
		var size := clampf(absf(input.finger_spin) / feel.full_kick, 0.0, 1.0)
		_knock(0.08 + 0.22 * size, 0.3 + 0.7 * size)


## Slow enough to count the arms: feel each one go by.
func _tick(seconds: float) -> void:
	_arm_turn += absf(state.seen_spin) * seconds
	if _arm_turn < ARM:
		return
	_arm_turn = fmod(_arm_turn, ARM)
	if absf(state.seen_spin) < feel.tick_below and _since_bump >= 1.0 / feel.ticks_a_second:
		_bump(feel.tick_strength)


func _rattle(reading: MotionReading) -> void:
	if reading.jolt > feel.rattle_from and _since_bump >= 1.0 / feel.ticks_a_second:
		var hard := clampf(inverse_lerp(feel.rattle_from, maxf(feel.rattle_full, feel.rattle_from + 1.0), reading.jolt), 0.0, 1.0)
		_knock(0.1 + 0.4 * hard, 0.1 + 0.5 * hard)
