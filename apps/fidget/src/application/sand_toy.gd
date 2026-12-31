class_name SandToy
extends Toy
## A tray of fine sand: draw with a finger, rake with two, shake it smooth.

const MOST_STROKES := 12
const SINK := 0.09  # s until a finger has sunk in
const RAKE_FROM := 0.013  # m between two fingers that makes them a rake
const FRAME := 0.006  # m of wood round the sand
const SHAKE_FROM := 5.0  # m/s2 before the sand starts to move
const SHAKE_FULL := 16.0
const TILT_FROM := 0.16  # lean, against how the phone is usually held
const TILT_FULL := 0.5
const TELL_AFTER := 0.35  # m drawn before the rake is mentioned
const SHAKE_AFTER := 1.4  # m drawn before shaking is mentioned

var spec := SandSpec.new()
## For the picture: what was drawn this frame, how loose the sand is (0..1), and
## which way it runs downhill (height for each metre).
var strokes: Array[SandStroke] = []
var loose := 0.0
var downhill := Vector2.ZERO
## The sand as last seen, handed on to the next screen's picture. Opaque here.
var print_of_sand: RefCounted

var _fingers := {}  # touch id -> Finger
var _rake_was: Array[Vector2] = []
var _sound_full := 0.35
var _rub := 0.5
var _heard := 0.0
var _drawn := 0.0
var _raked := false
var _time := 0.0


class Finger:
	var at := Vector2.ZERO
	var was := Vector2.ZERO
	var held := 0.0


func reach() -> Vector2:
	return spec.half + Vector2.ONE * FRAME


func reach_in_well() -> Vector2:
	return (spec.half + Vector2.ONE * FRAME) * 0.92


func dress(data: Dictionary, material: String) -> void:
	spec = SandSpec.from_dict(data, material)
	var feel := _part(data, "feel")
	_sound_full = SafeRead.float_in(feel, "fullSpeed", _sound_full, 0.05, 3.0)
	_rub = SafeRead.float_in(feel, "rub", _rub, 0.0, 1.0)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_voice(ToyVoice.from_dict(_part(_part(_part(data, "materials"), material), "voice")))


func take_over(other: Toy) -> void:
	super(other)
	print_of_sand = (other as SandToy).print_of_sand


## A breath over the sand: it settles as the tray is put down.
func greet() -> void:
	loose = 0.12


func press(id: int, at: Vector2) -> bool:
	var beyond := at.abs() - spec.half
	if maxf(beyond.x, beyond.y) > FRAME:
		return false
	var finger := Finger.new()
	finger.at = _inside(at)
	finger.was = finger.at
	_fingers[id] = finger
	_rake_was.clear()
	return true


func move(id: int, to: Vector2) -> void:
	var finger: Finger = _fingers.get(id)
	if finger != null:
		finger.at = _inside(to)


func lift(id: int) -> void:
	_fingers.erase(id)
	_rake_was.clear()


func let_go() -> void:
	_fingers.clear()
	_rake_was.clear()


func is_held() -> bool:
	return not _fingers.is_empty()


func is_raking() -> bool:
	return not _rake_was.is_empty()


func is_resting() -> bool:
	return not is_held() and loose == 0.0 and downhill == Vector2.ZERO


func advice() -> String:
	if _drawn > SHAKE_AFTER:
		return "Shake to smooth the sand"
	return "Two fingers make a rake" if _drawn > TELL_AFTER and not _raked else ""


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	strokes.clear()
	if print_of_sand != null:  # the player's own drawing stays as it is
		return
	# An unseen finger draws slow rings, then the sand is smoothed again.
	var before := _time
	_time = fmod(_time + seconds, 17.0)
	loose = smoothstep(14.0, 14.5, _time) * (1.0 - smoothstep(16.0, 16.8, _time))
	if _time < before or _time > 13.0:
		return
	strokes.append(SandStroke.make(_ring(before), _ring(_time), spec.finger * minf(_time / 0.3, 1.0), before == 0.0))


func _ring(time: float) -> Vector2:
	return Vector2.from_angle(time * 1.9 + 1.0) * lerpf(0.002, spec.half.x * 0.84, time / 13.0)


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	strokes.clear()
	var fastest := 0.0
	var ids := _fingers.keys()
	for id: int in ids:
		var finger: Finger = _fingers[id]
		var gone := finger.was.distance_to(finger.at)
		fastest = maxf(fastest, gone / maxf(seconds, 0.001))
		_drawn += gone
	if ids.size() == 2 and _fingers[ids[0]].at.distance_to(_fingers[ids[1]].at) > RAKE_FROM:
		_rake(_fingers[ids[0]].at, _fingers[ids[1]].at)
	else:
		_rake_was.clear()
		for id: int in ids:
			if strokes.size() < MOST_STROKES:
				var finger: Finger = _fingers[id]
				strokes.append(SandStroke.make(finger.was, finger.at, spec.finger * Vector2(1.0, clampf((finger.held + seconds) / SINK, 0.25, 1.0)), finger.held == 0.0))
	for id: int in ids:
		var finger: Finger = _fingers[id]
		finger.was = finger.at
		finger.held += seconds
	var shaken := _shake(reading, seconds)
	# Grains rubbing on grains: louder and brighter the faster they are pushed.
	var goal := maxf(clampf(fastest / _sound_full, 0.0, 1.0), shaken)
	_heard = lerpf(_heard, goal, 1.0 - exp(-seconds * 30.0))
	_sound.follow(_heard * 60.0, 1.0, _heard * _rub, 1.0 if _hand_above(reading, seconds) else 0.0)


## Teeth in a row from one finger to the other.
func _rake(one: Vector2, other: Vector2) -> void:
	var teeth := clampi(roundi(one.distance_to(other) / spec.tooth_gap) + 1, 3, MOST_STROKES)
	var starts := _rake_was.size() != teeth
	var now: Array[Vector2] = []
	for i in teeth:
		now.append(one.lerp(other, float(i) / (teeth - 1)))
	for i in teeth:
		strokes.append(SandStroke.make(now[i] if starts else _rake_was[i], now[i], spec.tooth, starts))
	_rake_was = now
	_raked = true


## Shaking makes sand flow like water; a clear tilt lets it slide. How much of
## that is heard.
func _shake(reading: MotionReading, seconds: float) -> float:
	var push := smoothstep(SHAKE_FROM, SHAKE_FULL, maxf(reading.push.length(), reading.jolt * 0.7))
	loose = maxf(push, move_toward(loose, 0.0, seconds * 1.6))
	if push > 0.3:
		_drawn = maxf(0.0, _drawn - seconds * 4.0)
	var steep := smoothstep(TILT_FROM, TILT_FULL, lean.length())
	downhill = lean.normalized() * -steep * 0.9 if steep > 0.0 else Vector2.ZERO
	return maxf(loose * 0.8, steep * 0.35)


func _inside(at: Vector2) -> Vector2:
	var most := spec.half - Vector2.ONE * 0.001
	return at.clamp(-most, most)
