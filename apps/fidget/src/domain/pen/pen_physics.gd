class_name PenPhysics
extends RefCounted
## Moves the button, the spring and the cam forward in time. Pure.

const SLICE := 0.000125
const LONGEST := 0.05
const CALM := 0.003  # m/s


static func step(state: PenState, pressed: bool, spec: PenSpec, seconds: float) -> PenState:
	var next := state.copy()
	var time := clampf(seconds, 0.0, LONGEST)
	if time <= 0.0 or (not pressed and is_calm(state, spec)):
		return next
	var slices := maxi(1, ceili(time / SLICE))
	var dt := time / slices
	var reach := spec.bottom + spec.hardest / spec.tip
	for slice in slices:
		next.finger = minf(next.finger + spec.down_speed * dt, reach) if pressed else maxf(next.finger - spec.up_speed * dt, 0.0)
		var force := -spec.push_back(next.down) - next.speed * spec.drag
		if next.finger > next.down:
			force += minf((next.finger - next.down) * spec.tip, spec.hardest)
		next.speed += force / spec.mass * dt
		var before := next.down
		next.down += next.speed * dt
		if before < spec.tooth and next.down >= spec.tooth:
			# The cam slips off its tooth and will come to rest in the next notch.
			next.writing = not next.writing
			next.cam = floorf(next.cam) + 0.5
			next.events.append([PenState.Event.TOOTH, next.speed])
		if next.down > spec.bottom:
			next.down = spec.bottom
			# Only an arrival is a knock; pressed against its stop it is still.
			if before < spec.bottom and next.speed > CALM:
				next.events.append([PenState.Event.BOTTOM, next.speed])
			next.speed = _thrown_back(next.speed, force, spec, dt)
		var rest := rest_of(next, spec)
		if next.down < rest:
			next.down = rest
			if before > rest and next.speed < -CALM:
				next.events.append([PenState.Event.REST, -next.speed])
				next.cam = ceilf(next.cam)
			next.speed = _thrown_back(next.speed, force, spec, dt)
	return next


## A bounce too small to outlast one slice of the push is no bounce.
static func _thrown_back(speed: float, force: float, spec: PenSpec, dt: float) -> float:
	var back := absf(speed) * spec.bounce
	return -signf(speed) * back if back > absf(force) / spec.mass * dt * 2.0 else 0.0


## Where the button stays once it is let go.
static func rest_of(state: PenState, spec: PenSpec) -> float:
	return spec.latched if state.writing else 0.0


static func is_calm(state: PenState, spec: PenSpec) -> bool:
	return state.finger <= 0.0 and absf(state.speed) <= CALM and absf(state.down - rest_of(state, spec)) < 1e-6
