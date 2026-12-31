class_name BubblePhysics
extends RefCounted
## Moves the bubbles forward in time. Pure: a step returns a new state.
##
## A dome pushes back harder and harder, gives way at its snap push, and from
## then on pulls itself through to the other side. Mass, spring and a soft
## fingertip decide when and how fast; nothing here says "pop now".

const SLICE := 0.0003
const LONGEST := 0.05
## Shares of the whole way: where the pull to the other side is strongest, and
## where a bubble counts as arrived.
const PULL_AT := 0.62
const ARRIVED := 0.93
const CALM_SPEED := 0.002
const CALM_PLACE := 1e-5


## `pressed` and `from_behind`: bubble -> how far from its middle (m).
static func step(state: BubbleState, pressed: Dictionary, from_behind: Dictionary, spec: BubbleSpec, seconds: float) -> BubbleState:
	var next := state.copy()
	var time := clampf(seconds, 0.0, LONGEST)
	if time <= 0.0:
		return next
	var slices := maxi(1, ceili(time / SLICE))
	for i in BubbleSpec.COUNT:
		if pressed.has(i) and _leans_on(next, i, spec):
			continue
		if pressed.has(i) or from_behind.has(i) or next.front[i] > 0.0 or next.back[i] > 0.0 or not is_calm(next, i, spec):
			_move(next, i, pressed.get(i, -1.0), from_behind.get(i, -1.0), spec, slices, time / slices)
	return next


## Bubble `i` rests in one of its two places.
static func is_calm(state: BubbleState, i: int, spec: BubbleSpec) -> bool:
	var depth := state.depth[i]
	return absf(state.speed[i]) < CALM_SPEED and minf(absf(depth), absf(depth - 2.0 * spec.high)) < CALM_PLACE


## Down, with the finger still on it: nothing moves until the finger does.
static func _leans_on(state: BubbleState, i: int, spec: BubbleSpec) -> bool:
	return state.side[i] == 1 and absf(state.speed[i]) < CALM_SPEED and state.back[i] <= 0.0 and state.front[i] >= spec.high * 2.0 + spec.hardest / spec.tip


## What the dome pushes back with when it is pushed in this deep (N). Negative:
## it pulls itself on to the other side.
static func resistance(depth: float, spec: BubbleSpec) -> float:
	var push := spec.snap_push()
	return _resistance(depth, spec.snap_depth(), push, push * spec.back, spec.high * 2.0)


static func _resistance(depth: float, snap: float, push: float, pull: float, whole: float) -> float:
	if depth <= 0.0:
		return 2.0 * push / snap * depth
	if depth < snap:
		var left := 1.0 - depth / snap
		return push * (1.0 - left * left)
	var pull_at := PULL_AT * whole
	if depth < pull_at:
		return lerpf(push, -pull, smoothstep(snap, pull_at, depth))
	var after := (depth - pull_at) / (whole - pull_at)
	if after < 1.0:
		return -pull * (1.0 - after * after)
	return pull * 2.0 * (after - 1.0)


static func _move(state: BubbleState, i: int, off_front: float, off_back: float, spec: BubbleSpec, slices: int, dt: float) -> void:
	var whole := spec.high * 2.0
	var push := spec.snap_push()
	var pull := push * spec.back
	var snap := spec.snap_depth()
	var mass := spec.mass()
	var keep := exp(-2.0 * spec.damping * sqrt(2.0 * push / snap / mass) * dt)
	var depth := state.depth[i]
	var speed := state.speed[i]
	var front := state.front[i]
	var back := state.back[i]
	var down := state.side[i] == 1
	var reach := whole + spec.hardest / spec.tip
	# Off the middle a push bends the rim too, so less of it reaches the dome.
	var use_front := 1.0 / (1.0 + spec.rim * pow(maxf(off_front, 0.0) / spec.radius, 2.0))
	var use_back := 1.0 / (1.0 + spec.rim * pow(maxf(off_back, 0.0) / spec.radius, 2.0))
	for slice in slices:
		front = minf(front + spec.down_speed * dt, reach) if off_front >= 0.0 else maxf(front - spec.up_speed * dt, 0.0)
		back = minf(back + spec.down_speed * dt, reach) if off_back >= 0.0 else maxf(back - spec.up_speed * dt, 0.0)
		var force := -_resistance(depth, snap, push, pull, whole)
		if front > depth:
			force += minf((front - depth) * spec.tip, spec.hardest) * use_front
		if back > whole - depth:
			force -= minf((back - whole + depth) * spec.tip, spec.hardest) * use_back
		speed = (speed + force / mass * dt) * keep
		depth += speed * dt
		if depth < whole * (1.0 - ARRIVED) if down else depth > whole * ARRIVED:
			down = not down
			state.snapped.append([i, speed])
	if not (off_front >= 0.0 or off_back >= 0.0) and front <= 0.0 and back <= 0.0 and absf(speed) < CALM_SPEED:
		for rest: float in [0.0, whole]:
			if absf(depth - rest) < CALM_PLACE * 2.0:
				depth = rest
				speed = 0.0
	state.side[i] = 1 if down else 0
	state.depth[i] = depth
	state.speed[i] = speed
	state.front[i] = front
	state.back[i] = back
