class_name LighterPhysics
extends RefCounted
## Moves a lid on its cam, a wheel on its flint, and the flame. Pure: a new
## state comes back.

const SLICE := 0.0005  # s: the lid bounces within a few thousandths
const LONGEST := 0.1
const HOLD := 30000.0  # how stiffly a finger holds the lid (1/s2)
const EASE := 330.0
const HARDEST := 9000.0  # rad/s2 a finger can give
const FLICK := 3600.0  # what a flicking thumb gives until the cam has slipped
const FASTEST := 55.0  # rad/s a flick goes for
const HEARD := 2.0  # rad/s: a slower touch makes no sound
const TOOTH := TAU / 44.0


## `held`: where a finger holds the lid (rad), NAN for nowhere. `flick`: 1 while
## a thumb flicks it open, -1 shut. `rolls`: how fast a thumb turns the wheel
## (rad/s), NAN when none is there.
static func step(state: LighterState, held: float, flick: int, rolls: float, spec: LighterSpec, seconds: float) -> LighterState:
	var next := state.copy()
	var time := clampf(seconds, 0.0, LONGEST)
	var slices := ceili(time / SLICE)
	for i in slices:
		_lid(next, held, flick, spec, time / slices)
	if time > 0.0:
		_wheel(next, rolls, spec, time)
		_fire(next, spec, time)
	return next


static func _lid(next: LighterState, held: float, flick: int, spec: LighterSpec, dt: float) -> void:
	var push := spec.snap(next.angle) - spec.drag * next.speed
	if not is_nan(held):
		push += clampf((held - next.angle) * HOLD - next.speed * EASE, -HARDEST, HARDEST)
	elif flick != 0 and next.speed * flick < FASTEST and (next.angle < spec.slips) == (flick > 0):
		push += FLICK * flick
	var before := next.angle
	next.speed += push * dt
	next.angle += next.speed * dt
	if (before < spec.slips) != (next.angle < spec.slips):
		next.events.append([LighterState.Event.SLIP, absf(next.speed)])
	if next.angle <= 0.0:
		next.angle = 0.0
		_hit(next, LighterState.Event.SHUT, spec.bounce)
	elif next.angle >= LighterSpec.OPENS_TO:
		next.angle = LighterSpec.OPENS_TO
		_hit(next, LighterState.Event.OPENED, spec.bounce_open)


static func _hit(next: LighterState, what: LighterState.Event, bounce: float) -> void:
	var hard := absf(next.speed)
	if hard < HEARD:
		next.speed = 0.0
		return
	next.events.append([what, hard])
	next.speed *= -bounce


static func _wheel(next: LighterState, rolls: float, spec: LighterSpec, time: float) -> void:
	if not next.is_open(spec):
		next.wheel_speed = 0.0
		next.struck = 0.0
		return
	if is_nan(rolls):
		next.wheel_speed = move_toward(next.wheel_speed, 0.0, spec.brake * time)
	else:
		next.wheel_speed = lerpf(next.wheel_speed, clampf(rolls, -250.0, 250.0), 1.0 - exp(-90.0 * time))
	var turned := next.wheel_speed * time
	var teeth := absi(floori((next.wheel + turned) / TOOTH) - floori(next.wheel / TOOTH))
	next.wheel = wrapf(next.wheel + turned, -PI, PI)
	var fast := absf(next.wheel_speed)
	if fast >= spec.lights:
		if next.struck == 0.0:
			next.events.append([LighterState.Event.SPARK, fast])
		next.struck += absf(turned)
		if next.struck >= spec.stroke and not next.lit and next.angle > spec.smothers:
			next.lit = true
			next.events.append([LighterState.Event.LIT, 1.0])
	else:
		if fast < spec.lights * 0.5:
			next.struck = 0.0
		if teeth > 0:
			next.events.append([LighterState.Event.TOOTH, fast])


static func _fire(next: LighterState, spec: LighterSpec, time: float) -> void:
	if next.lit and next.angle < spec.smothers:
		next.lit = false
		next.events.append([LighterState.Event.OUT, 1.0])
	next.flame = lerpf(next.flame, 1.0 if next.lit else 0.0, 1.0 - exp(-time * (spec.grows if next.lit else 28.0)))
	if not next.lit and next.flame < 0.01:
		next.flame = 0.0
