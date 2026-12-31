class_name MusicboxToy
extends Toy
## A bare music box: wind it with the key and it plays; a finger on the cylinder
## holds it, a finger across the comb plucks it.

enum Metal { CLICK, STOPS }

const METALS: Array[String] = ["click", "stops"]
const LOOKS_DOWN := 1.05  # rad from level
const BUMPS_APART := 0.16
## Where things are (m), from the middle of the movement: x right, y up, z to the player.
const KEY := Vector3(-0.0125, 0.026, -0.0105)
const KEY_WIDE := 0.021
const AXLE := Vector3(0.0105, 0.005, -0.0096)
const DRUM := Vector2(0.0105, 0.0075)
const TIPS := Vector3(0.0022, 0.005, -0.0031)  # of the first tooth
const PITCH := 0.000906
const COMB_LONG := 0.022
const FINGER_PLUCKS := 0.55
const TITLE_FOR := 3.0
const GREETS_WITH := 2.2  # turns already wound

var state := MusicboxState.new()
var spec := MusicboxSpec.new()
## For the picture: since each tooth was last let go (s).
var rang := PackedFloat32Array()

var _fingers := {}  # touch id -> Finger
var _loud := 0.5
var _clicks := 0.3
var _tap := 0.35
var _title_for := 0.0
var _started := false


class Finger:
	enum Does { NOTHING, WINDS, HOLDS, PLUCKS }
	var does := Does.NOTHING
	var angle := 0.0
	var turned := 0.0
	var tooth := -1
	var at := Vector2.ZERO


func _init(sensor: MotionSensor, sound: ToySound, haptics: ToyHaptics) -> void:
	super(sensor, sound, haptics)
	rang.resize(MusicboxSpec.TEETH)
	rang.fill(100.0)


func reach() -> Vector2:
	return Vector2(0.0315, 0.040)


func reach_in_well() -> Vector2:
	return Vector2(0.034, 0.040)


func dress(data: Dictionary, material: String) -> void:
	var before := spec.title
	spec = MusicboxSpec.from_dict(data, material)
	if before != spec.title:
		state.place = 0.995  # another cylinder starts at its beginning
		_title_for = TITLE_FOR
	var feel := _part(data, "feel")
	_loud = SafeRead.float_in(feel, "loud", _loud, 0.0, 1.0)
	_clicks = SafeRead.float_in(feel, "clicks", _clicks, 0.0, 1.0)
	_tap = SafeRead.float_in(feel, "tap", _tap, 0.0, 1.0)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_voice(ToyVoice.from_dict(_part(data, "voice")))
	for i in METALS.size():
		_sound.set_metal(i, MetalSound.from_dict(_part(_part(data, "metals"), METALS[i]), 1.0))
	if _started and state.wound < 1.0:
		state.wound = 1.0  # a new tune is heard at once


func take_over(other: Toy) -> void:
	super(other)
	var box := other as MusicboxToy
	state.key = box.state.key


## Somebody has wound it a little already.
func greet() -> void:
	_started = true
	state = state.copy()
	state.wound = maxf(state.wound, GREETS_WITH)


## Where a place on the movement is seen (m from the picture's middle).
static func seen_at(place: Vector3) -> Vector2:
	return Vector2(place.x, place.y * cos(LOOKS_DOWN) - place.z * sin(LOOKS_DOWN))


func press(id: int, at: Vector2) -> bool:
	if absf(at.x) > reach().x * 1.1 or absf(at.y) > reach().y * 1.05:
		return false
	var finger := Finger.new()
	finger.at = at
	var key := at - seen_at(KEY)
	if key.length() < KEY_WIDE and at.x < AXLE.x - DRUM.x:
		finger.does = Finger.Does.WINDS
		finger.angle = _round_key(at)
	elif absf(at.x - AXLE.x) < DRUM.x + 0.002 and absf(at.y - seen_at(AXLE).y) < DRUM.y:
		finger.does = Finger.Does.HOLDS
		if state.speed > 0.0:
			_sound.clank(Metal.STOPS, _clicks * 0.5, 0.2)
	elif _tooth_at(at) >= 0:
		finger.does = Finger.Does.PLUCKS
		_pluck_by_hand(finger, at)
	_fingers[id] = finger
	return true


func move(id: int, to: Vector2) -> void:
	var finger: Finger = _fingers.get(id)
	if finger == null:
		return
	if finger.does == Finger.Does.WINDS:
		var now := _round_key(to)
		if (to - seen_at(KEY)).length() > 0.003:
			finger.turned -= angle_difference(finger.angle, now)
		finger.angle = now
	elif finger.does == Finger.Does.PLUCKS:
		_pluck_by_hand(finger, to)
	finger.at = to


func lift(id: int) -> void:
	_fingers.erase(id)


func let_go() -> void:
	_fingers.clear()


func is_held() -> bool:
	return not _fingers.is_empty()


func is_resting() -> bool:
	return not is_held() and state.speed == 0.0 and state.wound <= 0.0


func advice() -> String:
	if _title_for > 0.0:
		return spec.title
	return "Turn the key to wind it" if state.wound <= 0.0 and not is_held() else ""


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	state = state.copy()
	state.wound = spec.holds
	state = MusicboxPhysics.step(state, 0.0, false, spec, seconds)
	_age_teeth(seconds)


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	_title_for = maxf(0.0, _title_for - seconds)
	var turned := 0.0
	var held := false
	for finger: Finger in _fingers.values():
		if finger.does == Finger.Does.HOLDS:
			held = true
		turned += maxf(finger.turned, 0.0)
		finger.turned = 0.0
	var was_full := state.full
	state = MusicboxPhysics.step(state, turned, held, spec, seconds)
	_age_teeth(seconds)
	for pluck in state.plucked:
		_ring(int(pluck.x), 1.0, pluck.y * seconds)
	if state.clicks > 0:
		for i in mini(state.clicks, 3):
			_sound.clank(Metal.CLICK, _clicks * randf_range(0.8, 1.0), -0.4)
		if _since_bump > BUMPS_APART:
			_bump(_tap)
	elif state.full and not was_full and turned > 0.0:
		_sound.clank(Metal.STOPS, _clicks, -0.4)
	_sound.follow(0.0, 1.0, 0.0, 1.0 if _hand_above(reading, seconds) else 0.0)


func _age_teeth(seconds: float) -> void:
	for i in rang.size():
		rang[i] = minf(rang[i] + seconds, 100.0)
	for pluck in state.plucked:
		rang[int(pluck.x)] = 0.0


## A note starts so long after the frame began, so the rhythm stays exact
## whatever the frame rate.
func _ring(tooth: int, hard: float, later: float) -> void:
	var side := lerpf(-0.15, 0.7, tooth / float(MusicboxSpec.TEETH - 1))
	_sound.pluck(tooth, spec.hertz[tooth], spec.fades[tooth], _loud * hard * randf_range(0.93, 1.0), side, later)


func _pluck_by_hand(finger: Finger, to: Vector2) -> void:
	var tooth := _tooth_at(to)
	if tooth < 0 or tooth == finger.tooth:
		return
	var from := finger.tooth if finger.tooth >= 0 else tooth
	finger.tooth = tooth
	for one in range(mini(from, tooth), maxi(from, tooth) + 1):
		if one != from or from == tooth:
			_ring(one, FINGER_PLUCKS, 0.004 * absi(one - from))
			rang[one] = 0.0


## The tooth under this place, -1 beside the comb.
func _tooth_at(at: Vector2) -> int:
	var tips := seen_at(TIPS)
	if at.y > tips.y or at.y < tips.y - COMB_LONG * sin(LOOKS_DOWN):
		return -1
	var tooth := floori((at.x - tips.x) / PITCH)
	return tooth if tooth >= 0 and tooth < MusicboxSpec.TEETH else -1


## The way from the key to a finger, as if seen from straight above.
func _round_key(at: Vector2) -> float:
	var off := at - seen_at(KEY)
	return Vector2(off.x, off.y / sin(LOOKS_DOWN)).angle()
