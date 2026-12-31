class_name BubbleToy
extends Toy
## A sheet of rubber bubbles: press them in, glide over them, turn it over.

const SWIPE := 0.006  # m a finger goes sideways before it takes the sheet
const BESIDE := 0.014  # m next to the sheet that still take hold of it
const TURN_FAR := 0.32  # rad after which it goes on over by itself
const TURN_QUICK := 0.05  # m/s of a flick that does the same
const FACE_DOWN := -6.0  # m/s2 of gravity through the screen
## Down and back within this time is turning it over; longer is someone lying
## in bed under the phone.
const OVER_WITHIN := 4.0
## A push goes on until the bubble gives way (or this long) even if the finger
## is already gone: rubber needs its 20 to 35 ms, more at the rim, and a quick
## tap or glide must never miss.
const PUSH_LASTS := 0.15
const GLIDE_STEP := 0.003  # m between the places looked at along a fast glide
const ONE_TAP := 0.05  # s between taps, so a fast glide doesn't buzz
const LIVELY_FOR := 1.2

var state := BubbleState.new()
var spec := BubbleSpec.new()
## Where a finger pushes each bubble, from its middle (m). For the picture.
var dents := {}

var _fingers := {}  # touch id -> Finger
var _full_pop := 3.0
var _tap := 0.45
var _spread := 0.07
var _ring := 0.011
var _goal := 0.0  # where the sheet turns to by itself (rad)
var _landing := false
var _face_down_for := 0.0
var _pushes := {}  # bubble -> [seconds left, from its middle (m)]
var _rising: Array[int] = []  # bubbles about to come up by themselves
var _since_pop := 9.0
var _ghost_wait := 0.6  # the home page's own finger
var _ghost_at := -1


class Finger:
	var start := Vector2.ZERO
	var at := Vector2.ZERO
	var fast := 0.0  # sideways (m/s)
	var moved := 0.0  # since the last frame (m)
	var bubble := -1
	var turning := false
	var from_edge := false
	var may_turn := false
	var turn_from := 0.0


func reach() -> Vector2:
	return spec.half() + Vector2(0.001, 0.001)


func reach_in_well() -> Vector2:
	return spec.half() * 0.94


func dress(data: Dictionary, material: String) -> void:
	spec = BubbleSpec.from_dict(data, material)
	var feel := _part(data, "feel")
	_full_pop = SafeRead.float_in(feel, "fullPop", _full_pop, 0.1, 30.0)
	_tap = SafeRead.float_in(feel, "tap", _tap, 0.0, 1.0)
	_spread = SafeRead.float_in(feel, "noteSpread", _spread, 0.0, 0.5)
	_ring = SafeRead.float_in(feel, "ring", _ring, 0.002, 0.3)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_voice(ToyVoice.from_dict(_part(_part(_part(data, "materials"), material), "voice")))


func take_over(other: Toy) -> void:
	super(other)
	state = (other as BubbleToy).state.copy()


## The bubbles that are down come up in a wave, and the sheet settles.
func greet() -> void:
	state.turn_speed = 2.2
	_rising.clear()
	for i in BubbleSpec.COUNT:
		if state.is_down(i):
			_rising.append(i)


func press(id: int, at: Vector2) -> bool:
	var half := spec.half()
	var beyond := at.abs() - half
	if maxf(beyond.x, beyond.y) > BESIDE:
		return false
	var finger := Finger.new()
	finger.start = at
	finger.at = at
	finger.from_edge = maxf(beyond.x, beyond.y) > -spec.border * 0.5
	finger.may_turn = finger.from_edge or state.count_down() == BubbleSpec.COUNT
	finger.bubble = -1 if finger.from_edge else _up_bubble(at)
	_push(finger.bubble, at)
	_fingers[id] = finger
	_rising.clear()
	return true


func move(id: int, to: Vector2) -> void:
	var finger: Finger = _fingers.get(id)
	if finger == null:
		return
	finger.moved += to.x - finger.at.x
	var was_at := finger.at
	finger.at = to
	if finger.turning:
		return
	var aside := absf(to.x - finger.start.x)
	if finger.may_turn and aside > SWIPE:
		finger.turning = true
		finger.start = to
		finger.turn_from = state.turn
		return
	if finger.from_edge:
		return
	var steps := maxi(1, ceili(was_at.distance_to(to) / GLIDE_STEP))
	for i in steps:
		var on_way := was_at.lerp(to, float(i + 1) / steps)
		if spec.at(on_way) != finger.bubble:
			finger.bubble = _up_bubble(on_way)
			_push(finger.bubble, on_way)


func lift(id: int) -> void:
	var finger: Finger = _fingers.get(id)
	if finger == null:
		return
	_fingers.erase(id)
	if finger.turning and (absf(state.turn) > TURN_FAR or absf(finger.fast) > TURN_QUICK):
		var way := signf(state.turn) if absf(state.turn) > TURN_FAR else signf(finger.fast)
		_goal = PI * way


func let_go() -> void:
	_fingers.clear()
	_pushes.clear()


func is_held() -> bool:
	return not _fingers.is_empty()


func is_resting() -> bool:
	if is_held() or state.turn != 0.0 or state.turn_speed != 0.0 or not _rising.is_empty() or not _pushes.is_empty():
		return false
	for i in BubbleSpec.COUNT:
		if not BubblePhysics.is_calm(state, i, spec):
			return false
	return true


func is_lively() -> bool:
	return is_held() or _since_pop < LIVELY_FOR


func advice() -> String:
	return "Swipe to turn it over" if state.count_down() == BubbleSpec.COUNT else ""


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	# An unseen finger presses one after another, then turns the sheet over.
	_ghost_wait -= seconds
	if _ghost_wait <= 0.0:
		if _ghost_at >= 0:
			_ghost_at = -1
			_ghost_wait = 0.75
		elif state.count_down() == BubbleSpec.COUNT:
			_goal = PI
			_ghost_wait = 1.6
		elif _goal == 0.0:
			_ghost_at = _next_up()
			_ghost_wait = 0.16
	dents = {} if _ghost_at < 0 else {_ghost_at: Vector2.ZERO}
	state = BubblePhysics.step(state, {} if _ghost_at < 0 else {_ghost_at: 0.0}, {}, spec, seconds)
	_turn(seconds, false)


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	_since_pop += seconds
	var pressed := {}
	dents = {}
	for i: int in _pushes.keys():
		pressed[i] = (_pushes[i][1] as Vector2).length()
		dents[i] = _pushes[i][1]
		_pushes[i][0] -= seconds
		if _pushes[i][0] <= 0.0 or state.is_down(i):
			_pushes.erase(i)
	var turning: Finger = null
	for finger: Finger in _fingers.values():
		finger.fast = lerpf(finger.fast, finger.moved / maxf(seconds, 0.001), 0.5)
		finger.moved = 0.0
		if finger.turning:
			turning = finger
		elif finger.bubble >= 0:
			var from_middle := finger.at - spec.middle(finger.bubble)
			pressed[finger.bubble] = from_middle.length()
			dents[finger.bubble] = from_middle
	state = BubblePhysics.step(state, pressed, _rise(), spec, seconds)
	for snap: Array in state.snapped:
		_pop(snap[0], snap[1])
	if turning != null:
		_goal = 0.0
		var before := state.turn
		state.turn = turning.turn_from + (turning.at.x - turning.start.x) / (spec.half().x * 1.25)
		state.turn_speed = (state.turn - before) / maxf(seconds, 0.001)
		if absf(state.turn) > PI * 0.5:
			turning.turn_from -= PI * signf(state.turn)
			_over()
	else:
		_turn(seconds, true)
	_watch_face_down(reading, seconds)
	_sound.follow(minf(absf(state.turn_speed) * 5.0, 70.0), 1.0, 0.0, 0.0)


func _pop(i: int, fast: float) -> void:
	var hard := clampf(absf(fast) / _full_pop, 0.0, 1.0)
	# Moulded rubber is never twice the same, so each bubble has its own note.
	var own := sin(i * 2.399 + 0.7) * _spread
	var up := 0.86 if fast < 0.0 else 1.0
	_since_pop = 0.0
	_sound.pop((0.35 + 0.6 * hard) * (1.0 if fast > 0.0 else 0.45), spec.middle(i).x / spec.half().x, spec.note() * (1.0 + own) * up, _ring)
	if fast > 0.0 and _since_bump > ONE_TAP:
		_bump(_tap)


## The sheet swings to where it is going, and lands.
func _turn(seconds: float, heard: bool) -> void:
	if _goal == 0.0 and state.turn == 0.0 and state.turn_speed == 0.0:
		return
	var left := minf(seconds, 0.05)
	while left > 0.0:
		var dt := minf(left, 0.004)
		left -= dt
		state.turn_speed += ((_goal - state.turn) * 170.0 - state.turn_speed * 19.0) * dt
		state.turn += state.turn_speed * dt
		if absf(state.turn) > PI * 0.5:
			_over()
	if _landing and absf(state.turn) < 0.12:
		_landing = false
		if heard:
			_knock(0.3, 0.1)
	if _goal == 0.0 and absf(state.turn) < 0.002 and absf(state.turn_speed) < 0.02:
		state.turn = 0.0
		state.turn_speed = 0.0


## Past upright: now the other side is seen.
func _over() -> void:
	var way := signf(state.turn)
	var angle := state.turn
	var speed := state.turn_speed
	state = state.turned_over(spec)
	state.turn = angle - PI * way
	state.turn_speed = speed
	_goal = 0.0
	_landing = true


## Lay the phone on its face and pick it up: so has the sheet been turned.
func _watch_face_down(reading: MotionReading, seconds: float) -> void:
	if reading.gravity.z < FACE_DOWN or (_face_down_for > 0.0 and reading.gravity.z < 0.0):
		_face_down_for += seconds
	elif _face_down_for > 0.0:
		if _face_down_for < OVER_WITHIN and not is_held():
			_goal = PI
		_face_down_for = 0.0


func _rise() -> Dictionary:
	if _rising.is_empty():
		return {}
	while not _rising.is_empty() and not state.is_down(_rising[0]):
		_rising.pop_front()
	return {} if _rising.is_empty() else {_rising[0]: 0.0}


func _push(i: int, at: Vector2) -> void:
	if i >= 0:
		_pushes[i] = [PUSH_LASTS, at - spec.middle(i)]


func _up_bubble(at: Vector2) -> int:
	var i := spec.at(at)
	return i if i >= 0 and not state.is_down(i) else -1


func _next_up() -> int:
	for k in BubbleSpec.COUNT:
		var i := (k * 7 + 5) % BubbleSpec.COUNT
		if not state.is_down(i):
			return i
	return -1
