class_name SwitchesToy
extends Toy
## Six real switches on one panel, all to be flipped for the pleasure of it.

enum Metal { GOES, TOGGLE_ON, TOGGLE_OFF, LEVER_ON, LEVER_OFF, COVER_OPEN, COVER_SHUT, ROCKER_ON, ROCKER_OFF, CATCH, OUT, ROTARY, CREAK, CLICK, KNOCK, UP, PANEL, DULL }
const METALS: Array[String] = ["goes", "toggleOn", "toggleOff", "leverOn", "leverOff", "coverOpen", "coverShut", "rockerOn", "rockerOff", "catch", "out", "rotary", "creak", "click", "knock", "up", "panel", "dull"]

const LOOKS_DOWN := 1.18  # rad from level
const LOOKS_AT := Vector2(0.0, 0.0035)  # the picture's middle, from the panel's
const PANEL := Vector2(0.031, 0.058)  # half
## Middle of each switch on the panel (m), as in SwitchesSpec.Part.
const PLACES: Array[Vector2] = [Vector2(-0.017, -0.002), Vector2(-0.017, 0.030), Vector2(0.014, 0.018), Vector2(-0.017, 0.049), Vector2(0.0, -0.0345), Vector2(0.014, 0.041), Vector2(0.014, -0.002)]
## How high above the panel a finger aims, and half the space it takes there (m).
const AIMS: Array[Vector3] = [Vector3(0.0085, 0.012, 0.012), Vector3(0.007, 0.011, 0.012), Vector3(0.011, 0.008, 0.004), Vector3(0.009, 0.012, 0.022), Vector3(0.021, 0.021, 0.012), Vector3(0.011, 0.011, 0.002), Vector3(0.0095, 0.0095, 0.006)]
const SHUT_AIM := Vector2(-0.017, 0.031)  # the shut cover lies lower
const NEAR := 0.005  # m a finger may miss
const A_TAP := 0.35  # s, and how far its finger may slip (m)
const TAP_SLIPS := 0.0025
const LEVER_ARM := 0.0050  # m a finger moves a lever to its middle
const COVER_ARM := 0.0120
const QUARTER := PI / 2.0
const CREAKS_EVERY := 0.10  # rad
const BUMPS_APART := 0.045
const SHAKEN := 26.0  # m/s2 that drops the cover
const SHOW_EVERY := 1.7
const GREETS_AFTER := 0.45  # s, when the panel has come close

var state := SwitchesState.new()
var spec := SwitchesSpec.new()

var _fingers := {}  # touch id -> Finger
var _loud := 0.6
var _tap := 0.6
var _panel := 0.18
var _creak := 0.12
var _varies := 0.012
var _creaked := 0.0
var _by_itself := false
var _greets_in := 0.0
var _next_show := 0.6
var _shows := 0


class Finger:
	var part := -1
	var from := Vector2.ZERO
	var base := Vector2.ZERO  # where the switch last came to rest under it
	var at := Vector2.ZERO
	var turned := 0.0
	var time := 0.0
	var slipped := false


func reach() -> Vector2:
	return Vector2(0.0335, 0.0600)


func dress(data: Dictionary, material: String) -> void:
	spec = SwitchesSpec.from_dict(data, material)
	var feel := _part(data, "feel")
	_loud = SafeRead.float_in(feel, "loud", _loud, 0.0, 1.0)
	_tap = SafeRead.float_in(feel, "tap", _tap, 0.0, 1.0)
	_panel = SafeRead.float_in(feel, "panel", _panel, 0.0, 1.0)
	_creak = SafeRead.float_in(feel, "creak", _creak, 0.0, 1.0)
	_varies = SafeRead.float_in(feel, "varies", _varies, 0.0, 0.1)
	dark_below = SafeRead.float_in(feel, "darkBelow", dark_below, 0.0, 1000.0)
	_sound.set_voice(ToyVoice.from_dict(_part(data, "voice")))
	var pitch := SafeRead.float_in(_part(_part(data, "materials"), material), "pitch", 1.0, 0.3, 2.0)
	for i in METALS.size():
		_sound.set_metal(i, MetalSound.from_dict(_part(_part(data, "metals"), METALS[i]), pitch))


func take_over(other: Toy) -> void:
	super(other)
	state = (other as SwitchesToy).state.copy()


## The metal toggle flips once by itself.
func greet() -> void:
	_by_itself = true
	_greets_in = GREETS_AFTER


## Where a place on the panel, so high above it, is seen (m from the panel's middle).
static func seen_at(on: Vector2, high: float) -> Vector2:
	return Vector2(on.x, on.y * sin(LOOKS_DOWN) + high * cos(LOOKS_DOWN))


func press(id: int, at: Vector2) -> bool:
	var spot := at + LOOKS_AT
	var part := part_at(spot)
	if part < 0 or _fingers.values().any(func(f: Finger) -> bool: return f.part == part):
		return false
	_by_itself = false
	_greets_in = 0.0
	var finger := Finger.new()
	finger.part = part
	finger.from = spot
	finger.base = spot
	finger.at = spot
	_fingers[id] = finger
	if part == SwitchesSpec.Part.ROCKER:
		var raised := -state.snaps[part].home  # its raised end is on the other side
		if (spot.x - PLACES[part].x) * raised > -0.001:
			state = SwitchesPhysics.tapped(state, part)
		else:
			_hit(Metal.DULL, 0.25, 0.0)
	return true


func move(id: int, to: Vector2) -> void:
	var finger: Finger = _fingers.get(id)
	if finger == null:
		return
	var spot := to + LOOKS_AT
	if finger.part == SwitchesSpec.Part.ROTARY:
		var middle := _aim_of(finger.part)
		var before := finger.at - middle
		var now := spot - middle
		if before.length() > 0.003 and now.length() > 0.003:
			finger.turned -= angle_difference(before.angle(), now.angle())
	finger.at = spot
	finger.slipped = finger.slipped or spot.distance_to(finger.from) > TAP_SLIPS


func lift(id: int) -> void:
	var finger: Finger = _fingers.get(id)
	if finger == null:
		return
	_fingers.erase(id)
	if not finger.slipped and finger.time < A_TAP and finger.part < SwitchesSpec.SNAPS and finger.part != SwitchesSpec.Part.ROCKER:
		state = SwitchesPhysics.tapped(state, finger.part)


func let_go() -> void:
	_fingers.clear()


func is_held() -> bool:
	return not _fingers.is_empty()


func is_resting() -> bool:
	return not is_held() and _greets_in <= 0.0 and state.is_still()


## The nearest switch, or -1 when none is near.
func part_at(spot: Vector2) -> int:
	var best := -1
	var least := NEAR
	for part: int in SwitchesSpec.Part.values():
		var is_shut := state.snaps[SwitchesSpec.Part.COVER].home < 0.0
		if part == SwitchesSpec.Part.LEVER and is_shut:
			continue
		var room := Vector2(AIMS[part].x, AIMS[part].y)
		if part == SwitchesSpec.Part.COVER and is_shut:
			room.y = 0.019
		var off := spot - _aim_of(part)
		# Inside, the one whose middle is nearer.
		var miss := (off.abs() - room).max(Vector2.ZERO).length() + (off / room).length() * 0.0005
		if miss < least:
			least = miss
			best = part
	return best


func show_off(reading: MotionReading, seconds: float) -> void:
	super(reading, seconds)
	const ORDER: Array[int] = [SwitchesSpec.Part.TOGGLE, SwitchesSpec.Part.ROCKER, SwitchesSpec.Part.COVER, SwitchesSpec.Part.ROTARY, SwitchesSpec.Part.LEVER]
	_next_show -= seconds
	if _next_show <= 0.0:
		_next_show = SHOW_EVERY
		state = SwitchesPhysics.tapped(state, ORDER[_shows % ORDER.size()])
		_shows += 1
	state = SwitchesPhysics.step(state, {}, [], spec, seconds)


func _play(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)
	if reading.push.length() > SHAKEN and state.is_on(SwitchesSpec.Part.COVER) and not is_held():
		state = SwitchesPhysics.tapped(state, SwitchesSpec.Part.COVER)
	if _greets_in > 0.0:
		_greets_in -= seconds
		if _greets_in <= 0.0:
			state = SwitchesPhysics.tapped(state, SwitchesSpec.Part.TOGGLE)
	var led := {}
	var down := []
	for finger: Finger in _fingers.values():
		finger.time += seconds
		if finger.part >= SwitchesSpec.SNAPS:
			down.append(finger.part)
		elif finger.slipped and finger.part != SwitchesSpec.Part.ROCKER:
			led[finger.part] = _leads(finger)
	var turns := state.snaps[SwitchesSpec.Part.ROTARY].turns
	state = SwitchesPhysics.step(state, led, down, spec, seconds)
	for finger: Finger in _fingers.values():
		if finger.part == SwitchesSpec.Part.ROTARY:
			finger.turned -= QUARTER * (state.snaps[finger.part].turns - turns)
		elif finger.part < SwitchesSpec.SNAPS and state.snaps[finger.part].free:
			finger.base = finger.at
	_creaks()
	for event: Array in state.events:
		_tell(event[0], event[1], event[2], event[3])
	_sound.follow(0.0, 1.0, 0.0, 1.0 if _hand_above(reading, seconds) else 0.0)


## Where a finger wants its switch, from how far it went since that last lay still.
func _leads(finger: Finger) -> float:
	var home := state.snaps[finger.part].home
	if finger.part == SwitchesSpec.Part.ROTARY:
		# A jump leaves the finger up to a quarter turn behind: it catches up first.
		finger.turned = maxf(finger.turned, -QUARTER)
		return home + finger.turned / QUARTER * 2.0
	var arm := COVER_ARM if finger.part == SwitchesSpec.Part.COVER else LEVER_ARM
	var went := (finger.at.y - finger.base.y) / arm
	# Past the stop the finger only slides along it.
	if went * home > 0.0:
		finger.base.y = finger.at.y
	return home + went


func _aim_of(part: int) -> Vector2:
	if part == SwitchesSpec.Part.COVER and state.snaps[part].home < 0.0:
		return seen_at(SHUT_AIM, 0.014)
	return seen_at(PLACES[part], AIMS[part].z)


## Winding the rotary up, its spring creaks.
func _creaks() -> void:
	var rotary := state.snaps[SwitchesSpec.Part.ROTARY]
	var wound := (rotary.at + 1.0) * 0.5 * QUARTER
	if rotary.free or wound < _creaked:
		_creaked = 0.0 if rotary.free else wound
	elif wound > _creaked + CREAKS_EVERY:
		_creaked = wound
		_hit(Metal.CREAK, _creak * randf_range(0.6, 1.0), 0.0, SwitchesSpec.Part.ROTARY)


func _tell(part: int, what: SwitchesState.Event, hard: float, later: float) -> void:
	var is_on := state.is_on(part)
	match what:
		SwitchesState.Event.GOES:
			if part != SwitchesSpec.Part.ROTARY and part != SwitchesSpec.Part.COVER:
				_hit(Metal.GOES, 0.30, later, part)
		SwitchesState.Event.LANDS:
			var metal := Metal.ROTARY
			var level := 1.0
			match part:
				SwitchesSpec.Part.TOGGLE: metal = Metal.TOGGLE_ON if is_on else Metal.TOGGLE_OFF
				SwitchesSpec.Part.LEVER: metal = Metal.LEVER_ON if is_on else Metal.LEVER_OFF
				SwitchesSpec.Part.ROCKER:
					metal = Metal.ROCKER_ON if is_on else Metal.ROCKER_OFF
					level = 0.8
				SwitchesSpec.Part.COVER: metal = Metal.COVER_OPEN if is_on else Metal.COVER_SHUT
			# A bounce is much softer than the landing.
			_hit(metal, level * hard * hard, later, part)
			if hard > 0.5:
				_hit(Metal.PANEL, _panel, later, part)
				_feel(1.0 if part != SwitchesSpec.Part.COVER else 0.6)
		SwitchesState.Event.CATCHES:
			_hit(Metal.CATCH, 0.7, later, part)
			_hit(Metal.PANEL, _panel * 0.7, later, part)
			_feel(0.7)
		SwitchesState.Event.CLICKS:
			_hit(Metal.CLICK, 0.45, later, part)
			_feel(0.5)
		SwitchesState.Event.BOTTOM:
			_hit(Metal.KNOCK if part == SwitchesSpec.Part.KEY else Metal.DULL, 0.20, later, part)
		SwitchesState.Event.OUT:
			_hit(Metal.UP if part == SwitchesSpec.Part.KEY else Metal.OUT, (0.10 if part == SwitchesSpec.Part.KEY else 0.55) * (0.4 + 0.6 * hard), later, part)
			if part == SwitchesSpec.Part.BUTTON and not is_on:
				_feel(0.6)


## No two flips sound quite the same.
func _hit(metal: Metal, strength: float, later: float, part := SwitchesSpec.Part.ROCKER) -> void:
	var level := _loud * strength * db_to_linear(randf_range(-1.5, 1.5))
	if level > 0.002:
		_sound.clank_at(metal, minf(level, 1.0), PLACES[part].x / PANEL.x * 0.6, later, 1.0 + randf_range(-_varies, _varies))


func _feel(share: float) -> void:
	if _since_bump > BUMPS_APART and not _by_itself:
		_bump(_tap * share)
