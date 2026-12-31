class_name SpinnerPhysics
extends RefCounted
## Moves a spinner forward in time. Pure: a step returns a new state.
##
##   inertia * change of spin = -(bearing * load + grease * w + drag * w^2)
##
## The constant bearing part makes a real spinner slow steadily and then stop
## dead, instead of fading out for ever. Work is done in fixed small slices, so
## the result doesn't depend on the screen's frame rate.

const SLICE := 1.0 / 480.0
## A longer pause (a phone call) is not played back.
const LONGEST := 0.25


static func step(state: SpinnerState, input: SpinnerInput, spec: SpinnerSpec, seconds: float) -> SpinnerState:
	var next := state.copy()
	next.held = input.finger != SpinnerInput.Finger.NONE
	var time := clampf(seconds, 0.0, LONGEST)
	if time <= 0.0:
		return next
	var slices := maxi(1, ceili(time / SLICE))
	var dt := time / slices
	var turning := input.turn / time
	var friction := spec.bearing * lerpf(1.0, maxf(0.0, input.bearing_load), spec.load_from_tilt)
	if input.hand_over:
		friction += spec.hand_brake * spec.inertia
	for i in slices:
		var before := next.spin - turning.z
		next.spin = _slowed(next.spin, turning.z, friction, spec, dt)
		next.spin = _touched(next.spin, turning.z, input, spec, dt)
		next.seen_spin = next.spin - turning.z
		next.angle += (before + next.seen_spin) * 0.5 * dt
		_wobble(next, turning, input, spec, dt)
	next.angle = fposmod(next.angle, TAU)
	return next


## Seconds until a spinner left alone comes to rest.
static func rest_time(spin: float, spec: SpinnerSpec) -> float:
	var state := SpinnerState.new()
	state.spin = spin
	var idle := SpinnerInput.new()
	var time := 0.0
	while state.spin != 0.0 and time < 3600.0:
		state = step(state, idle, spec, 0.1)
		time += 0.1
	return time


## The bearing pulls the spin towards the phone's own turning; air towards rest.
static func _slowed(spin: float, phone: float, friction: float, spec: SpinnerSpec, dt: float) -> float:
	var against := spin - phone
	var bearing := (friction + spec.grease * absf(against)) / spec.inertia
	spin = phone + move_toward(against, 0.0, bearing * dt)
	return move_toward(spin, 0.0, spec.drag * spin * spin / spec.inertia * dt)


static func _touched(spin: float, phone: float, input: SpinnerInput, spec: SpinnerSpec, dt: float) -> float:
	var seen := spin - phone
	var grip := clampf(input.grip, 0.0, 1.0)
	match input.finger:
		SpinnerInput.Finger.CAP:
			seen = move_toward(seen, 0.0, spec.cap_brake * grip * dt)
		SpinnerInput.Finger.ARMS:
			var finger := input.finger_spin
			if absf(finger) < spec.still_below:
				seen = move_toward(seen, finger, spec.brake * grip * dt)  # held still
			elif seen * finger < 0.0:
				seen = move_toward(seen, 0.0, spec.brake * grip * dt)  # against the spin
			else:
				var goal := clampf(finger * spec.assist, -spec.top_speed, spec.top_speed)
				if absf(goal) > absf(seen):
					seen = move_toward(seen, goal, spec.push * grip * dt)  # a flick
				else:
					seen = move_toward(seen, goal, spec.graze * grip * dt)  # brushed by faster arms
	return phone + seen


## A spinning weight answers a tilt at right angles, and springs back.
static func _wobble(state: SpinnerState, turning: Vector3, input: SpinnerInput, spec: SpinnerSpec, dt: float) -> void:
	var stiff := TAU * spec.wobble_hz
	var force := Vector2(turning.y, -turning.x) * state.spin * spec.wobble_turn + input.shove * spec.wobble_push
	force -= state.wobble * stiff * stiff + state.wobble_speed * 2.0 * spec.wobble_damping * stiff
	state.wobble_speed += force * dt
	state.wobble += state.wobble_speed * dt
	if state.wobble.length() > spec.wobble_most:
		state.wobble = state.wobble.limit_length(spec.wobble_most)
		state.wobble_speed *= 0.5
