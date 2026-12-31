class_name SliderToy
extends Toy
## Two magnetic plates: push the upper one until it snaps to the next place.

const ONE_TAP := 0.07  # s between taps: snaps are felt, never a buzz
const FELT_FROM := 0.12  # softer ones are only heard
const ONE_CLACK := 0.012  # s: the echo of a landing is part of it
const WAY_AFTER := 0.0008  # m a finger goes before it counts as pushing that way
const SHAKEN := 14.0  # m/s2 that makes the loose magnets rattle
const TELL_AFTER := 8  # snaps along before the other way is mentioned
const SHOW_EVERY := 1.5  # s between its own moves on the home page
const SHOW_PUSH := 0.28
const GREET_AFTER := 0.5  # s: when it has come out of its well

var state := SliderState.new()
var spec := SliderSpec.new()

var _margin := 0.004
var _full_clack := 1.6
var _tap := 0.55
var _let_go := 0.16
var _rub := 0.22
var _tock := 0.55
var _tock_note := 430.0
var _grips := {}  # touch id -> SliderGrip
var _targets := {}  # touch id -> where the finger is now
var _turns := {}  # touch id -> where its way was last looked at
var _since_clack := 1.0
var _since_rattle := 1.0
var _snaps := 0
var _went_aside := false
var _ghost: SliderGrip  # an unseen thumb, or null
var _ghost_wait := SHOW_EVERY
var _ghost_time := 0.0
var _ghost_from := Vector2.ZERO
var _ghost_to := Vector2.ZERO
var _greeting := false


func _init(sensor: MotionSensor, sound: ToySound, haptics: ToyHaptics) -> void:
	super(sensor, sound, haptics)
	state.place = spec.seat(1)


func reach() -> Vector2:
	return spec.half + spec.farthest()


func reach_in_well() -> Vector2:
	return spec.half + Vector2(0.004, spec.pitch * 0.5)


func dress(data: Dictionary, material: String) -> void:
	spec = SliderSpec.from_dict(data, material)
	_margin = SafeRead.float_in(_part(data, "touch"), "margin", _margin, 0.0, 0.02)
	var feel := _part(data, "feel")
	_full_clack = SafeRead.float_in(feel, "fullClack", _full_clack, 0.1, 10.0)
	_tap = SafeRead.float_in(feel, "tap", _tap, 0.0, 1.0)
	_let_go = SafeRead.float_in(feel, "letGo", _let_go, 0.0, 1.0)
	_rub = SafeRead.float_in(feel, "rub", _rub, 0.0, 1.0)
	_tock = SafeRead.float_in(feel, "tock", _tock, 0.0, 1.0)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	var voice := ToyVoice.from_dict(_part(_part(_part(data, "materials"), material), "voice"))
	_tock_note = voice.notes[0] * 0.2
	_sound.set_voice(voice)


func take_over(other: Toy) -> void:
	super(other)
	state = (other as SliderToy).state.copy()


## Slides itself one place over, so its snap is known before it is touched.
func greet() -> void:
	_greeting = true
	_ghost_wait = GREET_AFTER


func press(id: int, at: Vector2) -> bool:
	var on_plate := state.to_plate(at)
	var beyond := on_plate.abs() - spec.half
	if maxf(beyond.x, beyond.y) > _margin:
		return false
	_greeting = false
	_ghost = null
	var grip := SliderGrip.new()
	grip.on_plate = on_plate
	grip.at = at
	grip.was_at = at
	_grips[id] = grip
	_targets[id] = at
	_turns[id] = at
	return true


func move(id: int, to: Vector2) -> void:
	if not _grips.has(id):
		return
	var grip: SliderGrip = _grips[id]
	# No farther than the plate can follow.
	_targets[id] = grip.on_plate + spec.inside(to - grip.on_plate)
	var gone: Vector2 = to - _turns[id]
	if gone.length() > WAY_AFTER:
		grip.way = gone.normalized()
		_turns[id] = to


func lift(id: int) -> void:
	_grips.erase(id)
	_targets.erase(id)
	_turns.erase(id)


func let_go() -> void:
	_grips.clear()
	_targets.clear()
	_turns.clear()


func is_held() -> bool:
	return not _grips.is_empty()


func is_resting() -> bool:
	return not is_held() and not _greeting and SliderPhysics.is_calm(state, spec)


func advice() -> String:
	return "It slides sideways too" if _snaps >= TELL_AFTER and not _went_aside else ""


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	var grips: Array[SliderGrip] = []
	_push_unseen(grips, seconds)
	state = SliderPhysics.step(state, grips, spec, seconds)


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	var hand := _hand_above(reading, seconds)
	var grips: Array[SliderGrip] = []
	for id: int in _grips:
		var grip: SliderGrip = _grips[id]
		grip.was_at = grip.at
		grip.at = _targets[id]
		grips.append(grip)
	if _greeting:
		_greeting = not _push_unseen(grips, seconds)
	state = SliderPhysics.step(state, grips, spec, seconds)
	_since_clack += seconds
	_since_rattle += seconds
	var landed := 0.0
	var left := 0.0
	for event: Array in state.passed:
		if event[0] == SliderState.Event.SEAT:
			landed = maxf(landed, event[1])
		else:
			left = maxf(left, event[1])
			_snaps += 0 if _greeting else 1
	if absf(state.place.x) > spec.across * 0.5:
		_went_aside = true
	var side := clampf(state.place.x / spec.farthest().x, -1.0, 1.0)
	if landed > 0.0 and _since_clack > ONE_CLACK:
		_since_clack = 0.0
		var hard := clampf(landed / _full_clack, 0.0, 1.0)
		_sound.strike(0.03 + 0.8 * pow(hard, 0.85), side)
		# Under the click, the short low knock of the whole plate.
		_sound.pop(_tock * hard, side, _tock_note, 0.008)
		if hard > FELT_FROM and _since_bump > ONE_TAP and not _greeting:
			_bump(_tap * (0.6 + 0.4 * hard))
	elif left > 0.0:
		# The magnets are loose in their pockets and jump over as they let go.
		_sound.strike(_let_go, side)
	elif reading.jolt > SHAKEN and _since_rattle > ONE_TAP and not is_held():
		_since_rattle = 0.0
		_sound.strike(minf(reading.jolt / 200.0, 0.2), side)
	var fast := state.speed.length()
	_sound.follow(minf(fast * 60.0, 60.0), 1.0, _rub * minf(fast / 0.25, 1.0), 1.0 if hand else 0.0)


## An unseen thumb pushes it to the other middle place, now and then. True when
## it has just done so.
func _push_unseen(grips: Array[SliderGrip], seconds: float) -> bool:
	if _ghost == null:
		_ghost_wait -= seconds
		if _ghost_wait > 0.0:
			return false
		_ghost = SliderGrip.new()
		_ghost_time = 0.0
		_ghost_from = state.place
		_ghost_to = spec.seat(1 if state.place.y > 0.0 else 2)
		_ghost.at = _ghost_from
		_ghost.way = (_ghost_to - _ghost_from).normalized()
	_ghost_time += seconds
	_ghost.was_at = _ghost.at
	_ghost.at = _ghost_from.lerp(_ghost_to, minf(_ghost_time / SHOW_PUSH, 1.0))
	grips.append(_ghost)
	if _ghost_time < SHOW_PUSH + 0.05:
		return false
	_ghost = null
	_ghost_wait = SHOW_EVERY
	return true
