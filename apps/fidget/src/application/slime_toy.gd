class_name SlimeToy
extends Toy
## A slab of slime: press, stretch, swirl, and burst the bubbles that come up.

enum Metal { WET, SMACK }

const METALS: Array[String] = ["wet", "smack"]
const BUBBLE_EVERY := 1.3  # s
const BUBBLES_FOR := 25.0  # s after the last touch
const CRACKLES := Vector2(0.024, 0.056)  # s between two wet bursts, as recorded
const LEAST_DRAG := 0.02  # m/s
const FULL_DRAG := 0.25
const BUMPS_APART := 0.05
const SHOW_ROUND := 5.0

var state := SlimeState.slab(SlimeSpec.new())
var spec := SlimeSpec.new()

var _fingers := {}  # touch id -> where (m)
var _next_bubble := 0.6
var _since_touch := 0.0
var _next_crackle := 0.0
var _wet := 0.5
var _pops := 0.55
var _tap := 0.5
var _show := 0.0


func reach() -> Vector2:
	return spec.half + Vector2.ONE * 0.0035


func reach_in_well() -> Vector2:
	return spec.half * 1.10


func dress(data: Dictionary, material: String) -> void:
	spec = SlimeSpec.from_dict(data, material)
	var feel := _part(data, "feel")
	_wet = SafeRead.float_in(feel, "wet", _wet, 0.0, 1.0)
	_pops = SafeRead.float_in(feel, "pops", _pops, 0.0, 1.0)
	_tap = SafeRead.float_in(feel, "tap", _tap, 0.0, 1.0)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_voice(ToyVoice.from_dict(_part(data, "voice")))
	for i in METALS.size():
		_sound.set_metal(i, MetalSound.from_dict(_part(_part(data, "metals"), METALS[i]), 1.0))


func take_over(other: Toy) -> void:
	super(other)
	state = (other as SlimeToy).state.copy()
	for grab in state.grabs:
		grab.held = false


## It quivers as if just set down.
func greet() -> void:
	var grab := SlimeState.Grab.new()
	grab.id = -1
	grab.held = false
	grab.at = Vector2(0.004, 0.006)
	grab.press = 0.8
	state.grabs.append(grab)


func press(id: int, at: Vector2) -> bool:
	if absf(at.x) > spec.half.x or absf(at.y) > spec.half.y:
		return false
	_fingers[id] = at
	_since_touch = 0.0
	return true


func move(id: int, to: Vector2) -> void:
	if _fingers.has(id):
		_fingers[id] = to


func lift(id: int) -> void:
	_fingers.erase(id)


func let_go() -> void:
	_fingers.clear()


func is_held() -> bool:
	return not _fingers.is_empty()


func is_resting() -> bool:
	return not is_held() and state.grabs.is_empty() and _since_touch > BUBBLES_FOR


## A slow finger swirls it.
func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	_show += seconds
	var a := _show * TAU / SHOW_ROUND
	state = SlimePhysics.step(state, {0: Vector2(sin(a) * 0.6, sin(a * 0.5) * 0.65) * spec.half}, spec, seconds)


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	_since_touch = 0.0 if is_held() else _since_touch + seconds
	state = SlimePhysics.step(state, _fingers, spec, seconds)
	for event: Array in state.events:
		_tell(event[0], event[1], event[2])
	_next_bubble -= seconds
	if _next_bubble <= 0.0 and _since_touch < BUBBLES_FOR:
		_next_bubble = BUBBLE_EVERY * randf_range(0.5, 1.5)
		var at := Vector2(randf_range(-0.8, 0.8), randf_range(-0.85, 0.85)) * spec.half
		state = SlimePhysics.with_bubble(state, at, randf_range(0.0009, 0.0026), spec)
	_squelch(seconds)
	_sound.follow(0.0, 1.0, 0.0, 1.0 if _hand_above(reading, seconds) else 0.0)


## A dragged finger makes many small wet bursts, never evenly.
func _squelch(seconds: float) -> void:
	_next_crackle -= seconds
	var fast := 0.0
	var side := 0.0
	for grab in state.grabs:
		if grab.held and grab.speed.length() > fast:
			fast = grab.speed.length()
			side = grab.at.x / spec.half.x
	if fast < LEAST_DRAG or _next_crackle > 0.0:
		return
	var much := clampf(fast / FULL_DRAG, 0.1, 1.0)
	_next_crackle = randf_range(CRACKLES.x, CRACKLES.y) * lerpf(2.6, 1.0, much)
	var size := randf()
	_sound.clank(Metal.WET, _wet * much * (0.06 + 0.24 * size * size), side * 0.6)
	if randf() < 0.35:
		_sound.pop(_wet * much * 0.16, side * 0.6, SlimeSpec.bubble_note(randf_range(0.0012, 0.006)), randf_range(0.004, 0.010))


func _tell(what: SlimeState.Event, at: Vector2, much: float) -> void:
	var side := at.x / spec.half.x * 0.6
	match what:
		SlimeState.Event.TOUCH:
			_sound.clank(Metal.SMACK, _wet * 0.30, side)
			_feel(0.5)
		SlimeState.Event.SLIP:
			_sound.clank(Metal.SMACK, _wet * (0.12 + 0.25 * much), side)
		SlimeState.Event.LEFT:
			_sound.clank(Metal.SMACK, _wet * (0.10 + 0.35 * clampf(much, 0.0, 1.0)), side)
			_sound.pop(_wet * 0.25, side, 260.0, 0.02)
		SlimeState.Event.BURST:
			_sound.pop(_pops, side, SlimeSpec.bubble_note(much), 0.012)
			_sound.clank(Metal.WET, _wet * 0.25, side)
			_feel(1.0)


func _feel(share: float) -> void:
	if _since_bump > BUMPS_APART:
		_bump(_tap * share)
