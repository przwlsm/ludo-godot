class_name WaterToy
extends Toy
## Small lights floating on dark water: touch the water for rings, push the
## candles, tilt the dish.

enum Metal { DIP, LAP, WAX }

const METALS: Array[String] = ["dip", "lap", "wax"]
const LOOKS_DOWN := 0.70  # rad from level
const AWAY := 0.80  # m from the eye to the picture's middle, which lies
const MIDDLE := -0.012  # so much above the calm water
const BUMPS_APART := 0.12
const STILL := 0.012  # rad and
const QUIET := 0.6  # m/s2 a steady hand makes anyway
const SHOW_EVERY := 2.6

var state := WaterState.calm(WaterSpec.new())
var spec := WaterSpec.new()
## For the picture (s).
var time := 0.0

var _fingers := {}  # touch id -> where (m)
var _wet := 0.5
var _lap := 0.4
var _touch := 0.35
var _tap := 0.3
var _bubbles: Array[Array] = []  # [in how many s, strength, side, note]
var _next_show := 0.4


func reach() -> Vector2:
	return Vector2(spec.half.x + 0.014, (spec.half.y + 0.009) * sin(LOOKS_DOWN) + 0.014)


func reach_in_well() -> Vector2:
	return reach() * 0.98


func dress(data: Dictionary, material: String) -> void:
	var many := spec.count
	spec = WaterSpec.from_dict(data, material)
	if spec.count != many:
		state = WaterState.calm(spec)
	var feel := _part(data, "feel")
	_wet = SafeRead.float_in(feel, "wet", _wet, 0.0, 1.0)
	_lap = SafeRead.float_in(feel, "lap", _lap, 0.0, 1.0)
	_touch = SafeRead.float_in(feel, "touch", _touch, 0.0, 1.0)
	_tap = SafeRead.float_in(feel, "tap", _tap, 0.0, 1.0)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_voice(ToyVoice.from_dict(_part(data, "voice")))
	for i in METALS.size():
		_sound.set_metal(i, MetalSound.from_dict(_part(_part(data, "metals"), METALS[i]), 1.0))


func take_over(other: Toy) -> void:
	super(other)
	state = (other as WaterToy).state.copy()
	time = (other as WaterToy).time


## A single drop falls.
func greet() -> void:
	var at := Vector2(0.012, -0.030)
	state = WaterPhysics.with_ring(state, at, 1.0)
	_bubbles.append([0.02, _wet * 0.5, 0.1, 1250.0])


## A place on the water, from where it is seen (m from the picture's middle).
static func water_at(seen: Vector2) -> Vector2:
	var eye := Vector2(cos(LOOKS_DOWN), sin(LOOKS_DOWN)) * AWAY + Vector2(0.0, MIDDLE)  # towards the player, up
	var on_picture := Vector2(-sin(LOOKS_DOWN), cos(LOOKS_DOWN)) * seen.y + Vector2(0.0, MIDDLE)
	var along := eye.y / (eye.y - on_picture.y)
	return Vector2(seen.x * along, -lerpf(eye.x, on_picture.x, along))


func press(id: int, at: Vector2) -> bool:
	var on := water_at(at)
	if spec.room(on) < 0.0:
		return false
	_fingers[id] = on
	return true


func move(id: int, to: Vector2) -> void:
	if _fingers.has(id):
		var on := water_at(to)
		var past := spec.room(on) - 0.003
		_fingers[id] = on + spec.to_wall(on) * minf(past, 0.0)


func lift(id: int) -> void:
	_fingers.erase(id)


func let_go() -> void:
	_fingers.clear()


func is_held() -> bool:
	return not _fingers.is_empty()


func is_resting() -> bool:
	return not is_held() and state.is_calm()


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	time += seconds
	_next_show -= seconds
	if _next_show <= 0.0:
		_next_show = SHOW_EVERY
		state = WaterPhysics.with_ring(state, Vector2(randf_range(-0.7, 0.7), randf_range(-0.7, 0.7)) * spec.half, 0.8)
	state = WaterPhysics.step(state, {}, Vector2.ZERO, Vector2.ZERO, spec, seconds)


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	time += seconds
	# Held against its usual pose, the water stays level while the dish leans.
	var level := lean * 0.5 if lean.length() > STILL else Vector2.ZERO
	var jerk := Vector2(reading.push.x, reading.push.y)
	jerk = jerk.limit_length(12.0) if jerk.length() > QUIET else Vector2.ZERO
	state = WaterPhysics.step(state, _fingers, level, jerk, spec, seconds)
	for event: Array in state.events:
		_tell(event[0], event[1], event[2])
	_drip(seconds)
	_sound.follow(0.0, 1.0, 0.0, 1.0 if _hand_above(reading, seconds) else 0.0)


## Water sounds by the air it swallows: small bubbles, a moment after the touch.
func _drip(seconds: float) -> void:
	for i in range(_bubbles.size() - 1, -1, -1):
		_bubbles[i][0] -= seconds
		if _bubbles[i][0] <= 0.0:
			var note: float = _bubbles[i][3]
			_sound.pop(_bubbles[i][1], _bubbles[i][2], note, clampf(9.0 / note, 0.003, 0.025))
			_bubbles.remove_at(i)


func _bubble(later: float, strength: float, side: float, low: float, high: float) -> void:
	if _bubbles.size() < 12:
		_bubbles.append([later, strength, side, exp(randf_range(log(low), log(high)))])


func _tell(what: WaterState.Event, at: Vector2, much: float) -> void:
	var side := clampf(at.x / spec.half.x, -1.0, 1.0) * 0.6
	match what:
		WaterState.Event.TOUCH:
			_sound.clank(Metal.DIP, _wet * 0.22 * much, side)
			_bubble(randf_range(0.005, 0.033), _wet * 0.55 * much, side, 450.0, 1100.0)
			if _since_bump > BUMPS_APART:
				_bump(_tap * (0.5 + 0.5 * much))
		WaterState.Event.LEFT:
			_bubble(0.01, _wet * 0.45 * much, side, 1000.0, 1900.0)
			if randf() < 0.6:
				_bubble(randf_range(0.04, 0.11), _wet * 0.30 * much, side, 1500.0, 2900.0)
		WaterState.Event.STIR:
			_sound.clank(Metal.DIP, _wet * 0.07 * much, side)
			if randf() < 0.35 + 0.4 * much:
				_bubble(randf_range(0.0, 0.03), _wet * randf_range(0.08, 0.30) * much, side, 600.0, 2400.0)
		WaterState.Event.CANDLES, WaterState.Event.WALL:
			_sound.clank(Metal.WAX, _touch * (0.15 + 0.6 * much), side)
		WaterState.Event.LAP:
			_sound.clank(Metal.LAP, _lap * (0.10 + 0.5 * much), side)
			for i in 1 + int(much * 3.0):
				_bubble(randf_range(0.0, 0.16), _wet * randf_range(0.06, 0.25) * much, side, 500.0, 2200.0)
