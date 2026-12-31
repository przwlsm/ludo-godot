class_name BallsToy
extends Toy
## Steel balls in a wooden tray: tilt it and they roll, meet and settle.

const FRAME := 0.006  # m of wood round the floor
const GRAB := 1.7  # ball sizes a finger may miss by and still take one
const ONE_CLICK := 0.014  # s between clicks of the same kind
const ONE_TAP := 0.13  # s between taps, so a busy tray never buzzes
const FELT_FROM := 0.3
const MOST_FELT := 0.45
const STILL := 0.6  # m/s2 a quiet hand makes anyway
const SHOW_PULL := 1.1  # m/s2 on the home page

var state: BallsState
var spec := BallsSpec.new()

var _full_click := 0.9
var _rim_note := 260.0
var _rumble := 160.0
var _held := {}  # touch id -> ball, or -1 for a finger that pushes
var _at := {}  # touch id -> where the finger is
var _was := {}  # touch id -> where it was a frame ago
var _since_click := 1.0
var _since_knock := 1.0
var _time := 0.0


func _init(sensor: MotionSensor, sound: ToySound, haptics: ToyHaptics) -> void:
	super(sensor, sound, haptics)
	state = BallsState.scattered(spec)


func reach() -> Vector2:
	return spec.half + Vector2.ONE * FRAME


func reach_in_well() -> Vector2:
	return (spec.half + Vector2.ONE * FRAME) * 0.92


func dress(data: Dictionary, material: String) -> void:
	spec = BallsSpec.from_dict(data, material)
	var feel := _part(data, "feel")
	_full_click = SafeRead.float_in(feel, "fullClick", _full_click, 0.05, 5.0)
	_rim_note = SafeRead.float_in(feel, "rimNote", _rim_note, 60.0, 2000.0)
	_rumble = SafeRead.float_in(feel, "rumble", _rumble, 0.0, 1000.0)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_voice(ToyVoice.from_dict(_part(_part(_part(data, "materials"), material), "voice")))


func take_over(other: Toy) -> void:
	super(other)
	state = (other as BallsToy).state.copy()


## One ball rolls into the others.
func greet() -> void:
	state.speed[0] += Vector2(0.32, -0.12)


func press(id: int, at: Vector2) -> bool:
	var beyond := at.abs() - spec.half
	if maxf(beyond.x, beyond.y) > FRAME:
		return false
	var best := -1
	var least := spec.radius * GRAB
	for i in BallsSpec.COUNT:
		var far := at.distance_to(state.place[i])
		if far < least and not _held.values().has(i):
			best = i
			least = far
	_held[id] = best
	_at[id] = at
	_was[id] = at
	return true


func move(id: int, to: Vector2) -> void:
	if _at.has(id):
		_at[id] = to


func lift(id: int) -> void:
	_held.erase(id)
	_at.erase(id)
	_was.erase(id)


func let_go() -> void:
	_held.clear()
	_at.clear()
	_was.clear()


func is_held() -> bool:
	return not _held.is_empty()


func is_resting() -> bool:
	return not is_held() and state.fastest() < 0.004


func is_lively() -> bool:
	return is_held() or state.fastest() > 0.15


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	_time += seconds
	state = BallsPhysics.step(state, Vector2.from_angle(_time * 0.8) * SHOW_PULL, {}, [], spec, seconds, BallsPhysics.COARSE)


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	# The real ground pulls them, and a tray that is moved leaves them behind.
	var push := Vector2(reading.push.x, reading.push.y).limit_length(25.0)
	var pull := -Vector2(reading.gravity.x, reading.gravity.y) - push * smoothstep(STILL, STILL * 2.5, push.length())
	var held := {}
	var fingers := []
	var room := spec.room()
	for id: int in _held:
		if _held[id] >= 0:
			held[_held[id]] = (_at[id] as Vector2).clamp(-room, room)
		else:
			fingers.append([_at[id], ((_at[id] - _was[id]) / maxf(seconds, 0.001)).limit_length(spec.top_speed)])
		_was[id] = _at[id]
	state = BallsPhysics.step(state, pull, held, fingers, spec, seconds)
	_since_click += seconds
	_since_knock += seconds
	var hush := 1.0 if _hand_above(reading, seconds) else 0.0
	_tell(BallsState.Hit.BALL)
	_tell(BallsState.Hit.RIM)
	_sound.follow(minf(state.fastest() * _rumble, 110.0), 1.0, 0.0, hush)


## Only the hardest knock of a kind is heard in one frame: together they are one.
func _tell(kind: BallsState.Hit) -> void:
	var hardest := 0.0
	var at := Vector2.ZERO
	for hit: Array in state.hits:
		if hit[0] == kind and hit[1] > hardest:
			hardest = hit[1]
			at = hit[2]
	if hardest <= 0.0 or (_since_click if kind == BallsState.Hit.BALL else _since_knock) < ONE_CLICK:
		return
	var hard := clampf(hardest / _full_click, 0.0, 1.0)
	var side := clampf(at.x / spec.half.x, -1.0, 1.0)
	if kind == BallsState.Hit.BALL:
		_since_click = 0.0
		_sound.strike(0.02 + 0.7 * pow(hard, 0.9), side)
	else:
		_since_knock = 0.0
		_sound.pop(0.75 * hard, side, _rim_note, 0.012)
	if hard > FELT_FROM and _since_bump > ONE_TAP:
		_bump(minf(hard, MOST_FELT))
