class_name FerroToy
extends Toy
## A dish of magnetic liquid with a magnet under every finger: it gathers,
## stands up in spikes, follows, and melts back when the finger goes.

const FRAME := 0.005  # m of dish round the liquid
const MOST_MAGNETS := 4
const ONE_DRIP := 0.045  # s between two small sounds
const ONE_TAP := 0.4
const RISE_FELT := 4  # spikes standing up together that a finger notices
const STILL := 0.6  # m/s2 a quiet hand makes anyway
const SHOW_ROUND := 7.0  # s
const SHOW_SLOWLY := 0.6  # calmer on the home page, and less to work out

var state: FerroState
var spec := FerroSpec.new()

var _magnets := {}  # touch id -> Magnet
var _leaving: Array[Magnet] = []
var _drip := 0.1
var _drip_note := 230.0
var _flow := 60.0
var _tap := 0.35
var _since_drip := 1.0
var _to_drip := 0
var _risen_lately := 0.0
var _time := 0.0


class Magnet:
	var at := Vector2.ZERO
	var near := 0.0


func _init(sensor: MotionSensor, sound: ToySound, haptics: ToyHaptics) -> void:
	super(sensor, sound, haptics)
	state = FerroState.puddle(spec)


func reach() -> Vector2:
	return spec.half + Vector2.ONE * FRAME


func reach_in_well() -> Vector2:
	return (spec.half + Vector2.ONE * FRAME) * 0.92


func dress(data: Dictionary, material: String) -> void:
	spec = FerroSpec.from_dict(data, material)
	var feel := _part(data, "feel")
	_drip = SafeRead.float_in(feel, "drip", _drip, 0.0, 1.0)
	_drip_note = SafeRead.float_in(feel, "dripNote", _drip_note, 60.0, 2000.0)
	_flow = SafeRead.float_in(feel, "flow", _flow, 0.0, 1000.0)
	_tap = SafeRead.float_in(feel, "tap", _tap, 0.0, 1.0)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_voice(ToyVoice.from_dict(_part(_part(_part(data, "materials"), material), "voice")))


func take_over(other: Toy) -> void:
	super(other)
	state = (other as FerroToy).state.copy()


func press(id: int, at: Vector2) -> bool:
	var beyond := at.abs() - spec.half
	if maxf(beyond.x, beyond.y) > FRAME or _magnets.size() >= MOST_MAGNETS:
		return false
	var magnet := Magnet.new()
	magnet.at = _inside(at)
	_magnets[id] = magnet
	return true


func move(id: int, to: Vector2) -> void:
	var magnet: Magnet = _magnets.get(id)
	if magnet != null:
		magnet.at = _inside(to)


func lift(id: int) -> void:
	if _magnets.has(id):
		_leaving.append(_magnets[id])
		_magnets.erase(id)


func let_go() -> void:
	for id: int in _magnets.keys():
		lift(id)


func is_held() -> bool:
	return not _magnets.is_empty()


func is_resting() -> bool:
	return not is_held() and _leaving.is_empty() and state.fastest() < 0.0015


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	seconds *= SHOW_SLOWLY
	_time = fmod(_time + seconds, SHOW_ROUND * 2.0)
	var round_at := _time / SHOW_ROUND * TAU
	var at := Vector2(sin(round_at) * 0.45, sin(round_at * 0.5) * 0.5) * spec.half
	# The unseen magnet goes away once each round, so the spikes melt and return.
	var near := smoothstep(0.0, 0.5, _time) * (1.0 - smoothstep(SHOW_ROUND * 1.6, SHOW_ROUND * 1.7, _time))
	state = FerroPhysics.step(state, [[at, near]] if near > 0.01 else [], Vector2.ZERO, spec, seconds)


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	var magnets := []
	for magnet: Magnet in _magnets.values():
		magnet.near = 1.0 - (1.0 - magnet.near) * exp(-spec.bring * seconds)
		magnets.append([magnet.at, magnet.near])
	for magnet in _leaving:
		magnet.near *= exp(-spec.bring * 2.0 * seconds)
		magnets.append([magnet.at, magnet.near])
	_leaving = _leaving.filter(func(magnet: Magnet) -> bool: return magnet.near > 0.02)
	var push := Vector2(reading.push.x, reading.push.y).limit_length(25.0)
	var slope := -Vector2(reading.gravity.x, reading.gravity.y) - push * smoothstep(STILL, STILL * 2.5, push.length())
	state = FerroPhysics.step(state, magnets, slope, spec, seconds)
	_tell(seconds)
	_sound.follow(minf(state.fastest() * _flow, 40.0), 1.0, 0.0, 1.0 if _hand_above(reading, seconds) else 0.0)


## Every spike that stands up is a small wet sound, one after the other; many at
## once are also felt, lightly.
func _tell(seconds: float) -> void:
	_since_drip += seconds
	_to_drip = mini(_to_drip + state.risen, 6)
	_risen_lately = _risen_lately * exp(-seconds * 12.0) + state.risen
	if _to_drip > 0 and _since_drip > ONE_DRIP:
		_to_drip -= 1
		_since_drip = 0.0
		var side := clampf(state.middle().x / spec.half.x, -1.0, 1.0)
		_sound.pop(_drip, side, _drip_note * (1.0 + 0.17 * ((_to_drip * 5) % 7)), 0.02)
	if _risen_lately >= RISE_FELT and _since_bump > ONE_TAP and is_held():
		_risen_lately = 0.0
		_bump(_tap)


func _inside(at: Vector2) -> Vector2:
	var most := spec.half - Vector2.ONE * 0.003
	return at.clamp(-most, most)
