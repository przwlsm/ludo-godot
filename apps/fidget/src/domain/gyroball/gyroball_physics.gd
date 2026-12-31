class_name GyroballPhysics
extends RefCounted
## Why circling the wrist speeds the wheel up: tilting the ball makes the wheel's
## axle walk round its groove, and while it walks faster than it would roll, its
## friction turns the wheel. Pure: a new state comes back.

const LONGEST := 0.05
const FOLLOWS := 9.0  # 1/s the axle takes up the wrist's circling
const HARDLY := 0.40  # share of the lift a wheel at rest gets; a real one gets none


## `circling`: circles of the wrist a second, either way round. `effort`: 0..1.
static func step(state: GyroballState, circling: float, effort: float, braked: bool, spec: GyroballSpec, seconds: float) -> GyroballState:
	var next := state.copy()
	var time := clampf(seconds, 0.0, LONGEST)
	if time <= 0.0 or not is_finite(circling) or not is_finite(effort):
		return next
	var goal := minf(absf(circling) * TAU * spec.ratio * spec.assist, spec.fastest)
	next.driven = goal > next.spin and effort > 0.0 and not braked
	if next.driven:
		var grips := lerpf(HARDLY, 1.0, smoothstep(30.0, 120.0, next.spin))
		next.spin = minf(next.spin + spec.lift * clampf(effort, 0.0, 1.0) * grips * time, goal)
	else:
		next.spin = maxf(next.spin - (spec.coast + spec.air * next.spin + (spec.brake if braked else 0.0)) * time, 0.0)
	var walks := circling * TAU if effort > 0.05 else 0.0
	next.ring_speed = lerpf(next.ring_speed, walks, 1.0 - exp(-time * FOLLOWS))
	next.ring_angle = fposmod(next.ring_angle + next.ring_speed * time, TAU)
	next.wheel_angle = fposmod(next.wheel_angle + next.spin * time, TAU)
	return next


static func with_push(state: GyroballState, spin: float, spec: GyroballSpec) -> GyroballState:
	var next := state.copy()
	if is_finite(spin):
		next.spin = clampf(maxf(next.spin, spin), 0.0, spec.fastest)
	return next
