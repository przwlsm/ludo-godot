class_name SwitchesPhysics
extends RefCounted
## Switches that finish by themselves. A spring pushes the lever away from its
## middle, so a finger only has to bring it there; the rest takes milliseconds and
## is worked out in tiny steps, whatever the frame rate. Pure: a new state comes back.

const LONGEST := 0.05
const SNAP_STEP := 0.00005  # s
const SPRING_STEP := 0.0001
const LETS_GO := 0.04  # this far past the middle the finger has lost it
const RESTS := 0.12  # share of a full landing that no longer bounces
const SHUTS_LEVER := -0.2  # the closing cover reaches the lever here


## `led`: Part -> where a finger wants it (-1..1). `down`: Parts a finger presses.
static func step(state: SwitchesState, led: Dictionary, down: Array, spec: SwitchesSpec, seconds: float) -> SwitchesState:
	var next := state.copy()
	var time := clampf(seconds, 0.0, LONGEST)
	if time <= 0.0:
		return next
	for part in SwitchesSpec.SNAPS:
		_snap(next, part, led.get(part, NAN), spec, time)
	var cover := next.snaps[SwitchesSpec.Part.COVER]
	var lever := next.snaps[SwitchesSpec.Part.LEVER]
	if cover.at < SHUTS_LEVER and lever.home > 0.0 and not lever.free:
		lever.pushed = true  # shutting the cover always switches off
	_button(next, down.has(SwitchesSpec.Part.BUTTON), spec, time)
	_key(next, down.has(SwitchesSpec.Part.KEY), spec, time)
	next.events.sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])
	return next


## A tap: it is pushed to the middle and falls to the other side.
static func tapped(state: SwitchesState, part: SwitchesSpec.Part) -> SwitchesState:
	var next := state.copy()
	if part < SwitchesSpec.SNAPS and not next.snaps[part].free:
		next.snaps[part].pushed = true
	return next


static func _snap(next: SwitchesState, part: int, led: float, spec: SwitchesSpec, time: float) -> void:
	var snap := next.snaps[part]
	var rate := spec.rate[part]
	var now := 0.0
	if not snap.free:
		if snap.pushed:
			var way := (snap.at + LETS_GO * snap.home) * snap.home
			var takes := way / spec.push[part]
			if takes > time:
				snap.at -= snap.home * spec.push[part] * time
				return
			now = maxf(takes, 0.0)
			_leaves(next, part, spec.push[part], now)
		elif not is_nan(led):
			if led * snap.home > -LETS_GO:
				snap.at = clampf(led, -1.0, 1.0)
				return
			_leaves(next, part, spec.push[part], 0.0)
		elif absf(snap.at - snap.home) > 0.001:
			snap.free = true  # let go too early: it falls back
			snap.speed = 0.0
			if absf(snap.at) < 0.01:
				snap.at = 0.01 * snap.home
		else:
			return
	while now < time and snap.free:
		now += SNAP_STEP
		snap.speed += (rate * rate * snap.at - spec.friction * rate * snap.speed) * SNAP_STEP
		snap.at += snap.speed * SNAP_STEP
		if absf(snap.at) < 1.0 or snap.at * snap.speed <= 0.0:
			continue
		var side := signf(snap.at)
		var hard := absf(snap.speed) / rate
		if side != snap.home:
			snap.turns += 1
		snap.home = side
		snap.at = side
		if hard >= RESTS:
			next.events.append([part, SwitchesState.Event.LANDS, minf(hard, 1.0), minf(now, time)])
			snap.speed *= -spec.springy
		if hard < RESTS or absf(snap.speed) < RESTS * rate:
			snap.speed = 0.0
			snap.free = false
			if part == SwitchesSpec.Part.ROTARY and side > 0.0:
				snap.at = -1.0  # a quarter turn on, it stands at the start of the next
				snap.home = -1.0


static func _leaves(next: SwitchesState, part: int, speed: float, now: float) -> void:
	var snap := next.snaps[part]
	snap.pushed = false
	snap.free = true
	snap.at = -LETS_GO * snap.home
	snap.speed = -snap.home * minf(speed, 30.0)
	next.events.append([part, SwitchesState.Event.GOES, 0.4, now])


static func _button(next: SwitchesState, down: bool, spec: SwitchesSpec, time: float) -> void:
	var button := next.button
	button.pressed = button.pressed or down
	if button.pressed:
		var speed := SwitchesSpec.BUTTON_DEEP / spec.button_down
		if not button.passed and button.deep + speed * time >= SwitchesSpec.BUTTON_CATCH:
			button.passed = true
			button.latched = not button.latched
			next.events.append([SwitchesSpec.Part.BUTTON, SwitchesState.Event.CATCHES, 1.0, maxf(SwitchesSpec.BUTTON_CATCH - button.deep, 0.0) / speed])
		_sinks(next, SwitchesSpec.Part.BUTTON, button, SwitchesSpec.BUTTON_DEEP, speed, down, time)
		return
	_springs(next, SwitchesSpec.Part.BUTTON, button, SwitchesSpec.BUTTON_RESTS if button.latched else 0.0, spec.button_out, time)


static func _key(next: SwitchesState, down: bool, spec: SwitchesSpec, time: float) -> void:
	var key := next.key
	key.pressed = key.pressed or down
	if key.pressed:
		var speed := SwitchesSpec.KEY_DEEP / spec.key_down
		if not key.passed and key.deep + speed * time >= SwitchesSpec.KEY_CLICK:
			key.passed = true
			next.events.append([SwitchesSpec.Part.KEY, SwitchesState.Event.CLICKS, 1.0, maxf(SwitchesSpec.KEY_CLICK - key.deep, 0.0) / speed])
		_sinks(next, SwitchesSpec.Part.KEY, key, SwitchesSpec.KEY_DEEP, speed, down, time)
		return
	_springs(next, SwitchesSpec.Part.KEY, key, 0.0, spec.key_out, time)


static func _sinks(next: SwitchesState, part: int, plunger: SwitchesState.Plunger, bottom: float, speed: float, held: bool, time: float) -> void:
	plunger.speed = 0.0
	if plunger.deep < bottom:
		var takes := (bottom - plunger.deep) / speed
		plunger.deep = minf(plunger.deep + speed * time, bottom)
		if takes <= time:
			next.events.append([part, SwitchesState.Event.BOTTOM, 1.0, takes])
	if plunger.deep >= bottom and not held:
		plunger.pressed = false


static func _springs(next: SwitchesState, part: int, plunger: SwitchesState.Plunger, goal: float, pull: float, time: float) -> void:
	if plunger.deep <= goal:
		plunger.deep = goal
		plunger.passed = false
		return
	var now := 0.0
	while now < time:
		now += SPRING_STEP
		plunger.speed -= pull * SPRING_STEP
		plunger.deep += plunger.speed * SPRING_STEP
		if part == SwitchesSpec.Part.KEY and plunger.deep < SwitchesSpec.KEY_AGAIN:
			plunger.passed = false
		if plunger.deep <= goal:
			next.events.append([part, SwitchesState.Event.OUT, clampf(-plunger.speed / 2.0, 0.0, 1.0), minf(now, time)])
			plunger.deep = goal
			plunger.speed = 0.0
			plunger.passed = false
			return
