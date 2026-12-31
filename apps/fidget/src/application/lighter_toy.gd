class_name LighterToy
extends Toy
## A flip lighter: open it with a finger, a tap or a flick of the wrist, roll the
## wheel, and close the lid over the flame.

enum Metal { SLIP, OPEN, STRIKE, SHUT }

const METALS: Array[String] = ["slip", "open", "strike", "shut"]
const NEAR_LID := 0.006  # m round the lid where a finger still counts
const NEAR_WHEEL := 0.0105
const NEAR_CASE := 0.006
const A_TAP := 0.28  # s, and how far its finger may slip (m)
const TAP_SLIPS := 0.004
const LEAST_ARM := 0.007  # m from the hinge where a finger can still turn the lid
const TAP_ROLLS := -75.0  # rad/s and s: a tap on the wheel is a short stroke
const TAP_LASTS := 0.05
const FLICK_REST := 0.5  # s between two flicks of the wrist
const TELL_AFTER := 3.0
const BURNS_ALONE := 150.0  # s nobody touches it before it burns down
const OPEN_VIEW := Vector2(-0.019, 0.0085)  # m: what is looked at, open and shut
const SHUT_VIEW := Vector2(0.0, -0.007)
const SHOW := 7.0  # s for one round on the home page

var state := LighterState.new()
var spec := LighterSpec.new()
## For the picture: the middle of what is seen (m), which way the flame leans
## (its tip's shift, of its height), how tall it burns now, and the flicker's time.
var looks_at := SHUT_VIEW
var flame_lean := Vector2.ZERO
var time := 0.0
var smoke := 0.0  # 1 just after the flame went out

var _lid_finger := -1
var _grip := 0.0  # rad between the finger and the lid
var _held := NAN
var _wheel_finger := -1
var _rolls := 0.0
var _rolled := 0.0  # m the thumb moved since the last frame
var _taps := {}  # touch id -> [seconds, where it began]
var _flick := 0
var _tap_roll := 0.0
var _since_flick := 1.0
var _since_click := 1.0
var _waiting := 0.0
var _alone := 0.0
var _show := 0.0
var _quiet := false
var _by_itself := false  # its own first snap is heard, not felt
var _lean_speed := Vector2.ZERO
var _wind := 0.0
var _loud := 0.55
var _tap := 0.6
var _wrist := 10.0
var _full := 60.0


func reach() -> Vector2:
	return Vector2(0.0405, 0.0465)


func reach_in_well() -> Vector2:
	return Vector2(0.043, 0.049)


func dress(data: Dictionary, material: String) -> void:
	spec = LighterSpec.from_dict(data)
	var feel := _part(data, "feel")
	_loud = SafeRead.float_in(feel, "loud", _loud, 0.0, 1.0)
	_tap = SafeRead.float_in(feel, "tap", _tap, 0.0, 1.0)
	_wrist = SafeRead.float_in(feel, "flick", _wrist, 2.0, 100.0)
	_full = SafeRead.float_in(feel, "fullHit", _full, 5.0, 500.0)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_voice(ToyVoice.from_dict(_part(data, "voice")))
	var pitch := SafeRead.float_in(_part(_part(data, "materials"), material), "pitch", 1.0, 0.3, 2.0)
	for i in METALS.size():
		_sound.set_metal(i, MetalSound.from_dict(_part(_part(data, "metals"), METALS[i]), pitch))


func take_over(other: Toy) -> void:
	super(other)
	var lighter := other as LighterToy
	state = lighter.state.copy()
	looks_at = lighter.looks_at
	flame_lean = lighter.flame_lean
	time = lighter.time


## Snaps shut once by itself, so its sound is known before it is touched.
func greet() -> void:
	_by_itself = true
	state.angle = maxf(state.angle, 1.3)
	state.speed = 0.0
	_flick = -1


func press(id: int, at: Vector2) -> bool:
	_by_itself = false
	var spot := at + looks_at
	_alone = 0.0
	if state.is_open(spec) and spot.distance_to(LighterSpec.WHEEL) < NEAR_WHEEL:
		_wheel_finger = id
		_rolls = 0.0
		_rolled = 0.0
	elif _on_lid(spot):
		_lid_finger = id
		_grip = wrapf(_around(spot) - state.angle, -PI, PI)
		_held = state.angle
	elif not _on_case(spot):
		_wind += 0.15 * signf(LighterSpec.FLAME_FROM.x - spot.x) if state.lit else 0.0
		return false
	_flick = 0
	_taps[id] = [0.0, spot]
	return true


func move(id: int, to: Vector2) -> void:
	var spot := to + looks_at
	var tap: Array = _taps.get(id, [])
	if tap.is_empty():
		return
	if id == _wheel_finger:
		# Down over the wheel, or from the chimney outwards: both roll it.
		var last: Vector2 = tap[2] if tap.size() > 2 else tap[1]
		_rolled += (spot.y - last.y) - (spot.x - last.x) * 0.5
		_taps[id] = [tap[0], tap[1], spot]
	elif id == _lid_finger and spot.distance_to(LighterSpec.HINGE) > LEAST_ARM:
		# The hand can go round further than the lid does.
		var wanted := _around(spot) - _grip
		_held = clampf(_held + wrapf(wanted - _held, -PI, PI), -0.05, LighterSpec.OPENS_TO + 0.05)
	if spot.distance_to(tap[1]) > TAP_SLIPS:
		_taps[id][0] = 9.0


func lift(id: int) -> void:
	if not _taps.has(id):
		return
	var tapped: bool = _taps[id][0] < A_TAP
	_taps.erase(id)
	if id == _wheel_finger:
		_wheel_finger = -1
		if tapped:
			_tap_roll = TAP_LASTS
		return
	if id == _lid_finger:
		_lid_finger = -1
		_held = NAN
		if tapped:
			_flick = -1 if state.is_open(spec) else 1
	elif tapped and not state.is_open(spec):
		_flick = 1


func let_go() -> void:
	_taps.clear()
	_lid_finger = -1
	_wheel_finger = -1
	_held = NAN


func is_held() -> bool:
	return not _taps.is_empty()


func is_resting() -> bool:
	return not is_held() and _flick == 0 and state.speed == 0.0 and state.flame == 0.0 and smoke <= 0.0 and looks_at.distance_to(_view_wanted()) < 1e-5


func advice() -> String:
	return "Roll the wheel down" if _waiting > TELL_AFTER else ""


## Opens, burns a while and shuts again.
func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	_quiet = true
	_show = fmod(_show + seconds, SHOW)
	_flick = 1 if _show > 1.0 and _show < 5.6 else -1
	if _show > 1.7 and _show < 1.8:
		_tap_roll = TAP_LASTS
	_go_on(reading, seconds)
	_quiet = false


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	for id: int in _taps:
		_taps[id][0] += seconds
	_alone += seconds
	_since_flick += seconds
	if not is_held() and absf(reading.turn.z) / maxf(seconds, 0.001) > _wrist and _since_flick > FLICK_REST:
		_since_flick = 0.0
		_by_itself = false
		_flick = -1 if state.is_open(spec) else 1
	if _alone > BURNS_ALONE:
		state.lit = false
	_go_on(reading, seconds)
	_waiting = _waiting + seconds if state.is_open(spec) and not state.lit and not is_held() else 0.0
	_sound.follow(0.0, 1.0, 0.0, 1.0 if _hand_above(reading, seconds) else 0.0)


func _go_on(reading: MotionReading, seconds: float) -> void:
	time += seconds
	_since_click += seconds
	var rolls := NAN
	if _wheel_finger >= 0:
		_rolls = _rolled / maxf(seconds, 0.001) / LighterSpec.WHEEL_RADIUS
		_rolled = 0.0
		rolls = _rolls
	elif _tap_roll > 0.0:
		_tap_roll -= seconds
		rolls = TAP_ROLLS
	state = LighterPhysics.step(state, _held, _flick, rolls, spec, seconds)
	for event: Array in state.events:
		_tell(event[0], event[1])
	if _flick != 0 and (state.angle > spec.slips) == (_flick > 0):
		_flick = 0
	smoke = maxf(0.0, smoke - seconds / 1.4)
	_sway(reading, seconds)
	aim_camera(1.0 - exp(-seconds * 7.0))


func _tell(what: LighterState.Event, speed: float) -> void:
	if what == LighterState.Event.OUT:
		smoke = 1.0
	if _quiet:
		return
	var hard := clampf(speed / _full, 0.0, 1.0)
	match what:
		LighterState.Event.SLIP:
			_sound.clank(Metal.SLIP, _loud * (0.14 + 0.2 * hard), -0.3)
			if not is_nan(_held):
				_bump(_tap * 0.5)
		LighterState.Event.OPENED:
			_sound.clank(Metal.OPEN, _loud * lerpf(0.1, 1.0, hard), -0.5)
			_click(hard)
		LighterState.Event.SHUT:
			_sound.clank(Metal.SHUT, _loud * lerpf(0.08, 1.0, hard))
			_click(hard)
		LighterState.Event.SPARK:
			_sound.clank(Metal.STRIKE, _loud * 0.75, 0.35)
			_bump(_tap * 0.7)
		LighterState.Event.TOOTH:
			_sound.clank(Metal.STRIKE, _loud * 0.05, 0.35)
		LighterState.Event.LIT:
			_sound.pop(0.10, 0.0, 95.0, 0.03)


func _click(hard: float) -> void:
	if hard > 0.12 and _since_click > 0.05 and not _by_itself:
		_since_click = 0.0
		_bump(_tap * clampf(0.4 + hard, 0.0, 1.0))


## A flame goes straight up however the phone is held, lags behind when it is
## moved, and gives way to a hand passing by.
func _sway(reading: MotionReading, seconds: float) -> void:
	var up := Vector2(reading.gravity.x, reading.gravity.y) / 9.81
	var flat := clampf(1.0 - up.length() * 1.6, 0.0, 1.0)  # lying on a table: keep it as drawn
	var wanted := (up + Vector2(0.0, flat)).limit_length(1.0)
	wanted.y = maxf(wanted.y, -0.3)
	wanted -= Vector2(reading.push.x, 0.0) * 0.05
	wanted.x += _wind
	_wind *= exp(-seconds * 7.0)
	var goal := Vector2(clampf(wanted.x, -1.2, 1.2), clampf(wanted.y, -0.3, 1.0) - 1.0)
	var left := minf(seconds, 0.05)
	while left > 0.0:
		var dt := minf(left, 0.005)
		left -= dt
		_lean_speed += ((goal - flame_lean) * 420.0 - _lean_speed * 22.0) * dt
		flame_lean += _lean_speed * dt


func aim_camera(share: float) -> void:
	looks_at = looks_at.lerp(_view_wanted(), share)


func _view_wanted() -> Vector2:
	return SHUT_VIEW.lerp(OPEN_VIEW, smoothstep(0.3, 2.6, state.angle))


## The angle of a place round the hinge; the lid turns the same way.
func _around(spot: Vector2) -> float:
	return (spot - LighterSpec.HINGE).angle()


func _on_lid(spot: Vector2) -> bool:
	var at := (spot - LighterSpec.HINGE).rotated(-state.angle)
	return at.x > -NEAR_LID and at.x < LighterSpec.HALF_WIDE * 2.0 + NEAR_LID and at.y > -0.001 and at.y < LighterSpec.LID_TALL + NEAR_LID


func _on_case(spot: Vector2) -> bool:
	return absf(spot.x) < LighterSpec.HALF_WIDE + NEAR_CASE and spot.y < 0.002 and spot.y > -LighterSpec.CASE_DEEP - NEAR_CASE
