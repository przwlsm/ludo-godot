class_name CradleToy
extends Toy
## Newton's cradle: lift a ball, let go, listen.

const FELT_FROM := 0.12  # softer clicks are only heard
const ONE_TAP := 0.2  # s between taps: vibration must never run together into a buzz
const MOST_FELT := 0.6  # the phone's heavy bump feels like an alarm here
const ONE_CLICK := 0.02  # s: a row's shock is one click, not four
const STILL := 0.8  # m/s2: a hand is never quite still; that much is ignored
const TREMOR := 0.015  # rad: a lean must change by this much before the balls follow
const LEVEL := 0.04  # rad: nobody holds a phone quite straight, but a cradle stands so

var state := CradleState.new()
var spec := CradleSpec.new()

var _full_click := 0.55
var _quietest := 0.03
var _held := {}  # touch id -> [ball, how far from its middle the finger is (rad)]
var _wanted := {}  # held ball -> the string angle under its finger
var _pull := Vector2(0.0, -9.81)
var _ground := Vector2(0.0, -9.81)
var _since_click := 1.0


func reach() -> Vector2:
	var side := spec.hook(CradleSpec.BALLS - 1).x + sin(spec.farthest) * spec.string + spec.radius
	return Vector2(side, 0.072)


func reach_in_well() -> Vector2:
	return Vector2(0.088, 0.078)


func dress(data: Dictionary, material: String) -> void:
	spec = CradleSpec.from_dict(data, material)
	var feel := _part(data, "feel")
	_full_click = SafeRead.float_in(feel, "fullClick", _full_click, 0.05, 5.0)
	_quietest = SafeRead.float_in(feel, "quietest", _quietest, 0.0, 0.5)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_voice(ToyVoice.from_dict(_part(_part(_part(data, "materials"), material), "voice")))


func take_over(other: Toy) -> void:
	super(other)
	state = (other as CradleToy).state.copy()


func greet() -> void:
	if is_resting():
		state.angle[0] = -0.42


## The nearest ball, if the finger is close enough to one.
func press(id: int, at: Vector2) -> bool:
	var best := -1
	var least := spec.radius * spec.grab
	for i in CradleSpec.BALLS:
		var far := at.distance_to(spec.ball_at(i, state.angle[i]))
		if far < least and not _is_taken(i):
			best = i
			least = far
	if best < 0:
		return false
	_held[id] = [best, spec.angle_to(best, at) - state.angle[best]]
	_wanted[best] = state.angle[best]
	return true


func move(id: int, to: Vector2) -> void:
	var hold: Variant = _held.get(id)
	if hold != null:
		_wanted[hold[0]] = clampf(spec.angle_to(hold[0], to) - hold[1], -spec.farthest, spec.farthest)


func lift(id: int) -> void:
	var hold: Variant = _held.get(id)
	if hold != null:
		_wanted.erase(hold[0])
		_held.erase(id)


func let_go() -> void:
	_held.clear()
	_wanted.clear()


func is_held() -> bool:
	return not _held.is_empty()


func is_resting() -> bool:
	return not is_held() and state.liveliest() < 0.02


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	state = CradlePhysics.step(state, CradleInput.new(), spec, seconds)
	# Kept going for ever, just below where it would tire.
	if state.liveliest() < 1.0 and absf(state.angle[0]) < 0.01 and _highest() < 0.12:
		state.speed[4] = 3.4


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	var input := CradleInput.new()
	input.hand_over = _hand_above(reading, seconds)
	input.held = _wanted
	var down := _down(reading)
	if absf(down.angle_to(_ground)) > TREMOR:
		_ground = down
	_pull = _pull.lerp(_ground, 1.0 - exp(-seconds * 5.0))
	var push := Vector2(reading.push.x, reading.push.y).limit_length(30.0)
	input.pull = _pull - push * smoothstep(STILL, STILL * 2.5, push.length())
	state = CradlePhysics.step(state, input, spec, seconds)
	_since_click += seconds
	if state.click > _quietest and _since_click > ONE_CLICK:
		_since_click = 0.0
		var hard := clampf(state.click / _full_click, 0.0, 1.0)
		_sound.strike(0.03 + 0.72 * pow(hard, 0.85), _side(state.click_at + 0.5))
		# A calm tap once a swing, never while a finger holds a ball.
		if not is_held() and hard > FELT_FROM and _since_bump > ONE_TAP:
			_bump(minf(hard, MOST_FELT))
	# The air a ball moves is heard as a breath, never more.
	_sound.follow(state.liveliest() * spec.real_string * 40.0, 1.0, 0.0, 1.0 if input.hand_over else 0.0)


## Where the balls fall: the real ground, seen from the front. Only the phone's
## sideways lean counts, so it is never magnified when the phone lies back.
func _down(reading: MotionReading) -> Vector2:
	var aside := asin(clampf(-reading.gravity.x / 9.81, -1.0, 1.0))
	var turn := aside * smoothstep(LEVEL, LEVEL * 4.0, absf(aside))
	return Vector2(0.0, -9.81).rotated(clampf(turn, -spec.tilt_most, spec.tilt_most))


func _highest() -> float:
	var most := 0.0
	for a in state.angle:
		most = maxf(most, absf(a))
	return most


func _side(ball: float) -> float:
	return ball / (CradleSpec.BALLS - 1) * 2.0 - 1.0


func _is_taken(ball: int) -> bool:
	return _wanted.has(ball)
