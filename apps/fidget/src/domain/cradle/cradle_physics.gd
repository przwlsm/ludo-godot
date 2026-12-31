class_name CradlePhysics
extends RefCounted
## Moves a Newton's cradle forward in time. Pure: a step returns a new state.
##
## Each ball is a pendulum. Strings are as far apart as the balls are wide, so
## two neighbours touch exactly when their angles meet. Clicks are settled pair
## by pair, over and over within one slice, as the shock runs through a real
## row: that alone makes one ball out for one in, and two for two. Each click is
## put back to the moment it really happened, so slices don't cost any energy.

const SLICE := 1.0 / 240.0
const LONGEST := 0.1
## Closer than this (rad) counts as touching.
const TOUCH := 1e-5
const MOST_PASSES := 12
## A ball pinched by a finger can't ring: its clicks are this much duller.
const PINCHED := 0.4


static func step(state: CradleState, input: CradleInput, spec: CradleSpec, seconds: float) -> CradleState:
	var next := state.copy()
	var time := clampf(seconds, 0.0, LONGEST)
	if time <= 0.0:
		return next
	var slices := maxi(1, ceili(time / SLICE))
	var dt := time / slices
	var keep := exp(-(spec.air + (spec.hand_air if input.hand_over else 0.0)) * dt)
	for i in slices:
		_swing(next, input, spec, dt, keep)
		_settle_clicks(next, input, spec, dt)
		_push_apart(next, input)
		for pair in CradleSpec.BALLS - 1:
			next.gap[pair] = maxf(next.gap[pair], next.angle[pair + 1] - next.angle[pair])
	return next


static func _swing(state: CradleState, input: CradleInput, spec: CradleSpec, dt: float, keep: float) -> void:
	for i in CradleSpec.BALLS:
		var a := state.angle[i]
		var v := state.speed[i]
		if input.held.has(i):
			v = clampf((float(input.held[i]) - a) * spec.follow, -spec.top_speed, spec.top_speed)
		else:
			v = (v + (input.pull.x * cos(a) + input.pull.y * sin(a)) / spec.real_string * dt) * keep
			v = move_toward(v, 0.0, spec.rub * dt)
		a += v * dt
		if absf(a) > spec.farthest:
			a = clampf(a, -spec.farthest, spec.farthest)
			v = 0.0
		state.angle[i] = a
		state.speed[i] = v


static func _settle_clicks(state: CradleState, input: CradleInput, spec: CradleSpec, dt: float) -> void:
	for again in MOST_PASSES:
		var quiet := true
		for i in CradleSpec.BALLS - 1:
			var closing := state.speed[i] - state.speed[i + 1]
			var over := state.angle[i] - state.angle[i + 1]
			if over < -TOUCH or closing <= 1e-9:
				continue
			quiet = false
			_click(state, input, spec, i, closing, clampf(over / closing, 0.0, dt))
		if quiet:
			return


## Balls `i` and `i + 1` met `ago` seconds before the end of this slice.
static func _click(state: CradleState, input: CradleInput, spec: CradleSpec, i: int, closing: float, ago: float) -> void:
	var left_held := input.held.has(i)
	var right_held := input.held.has(i + 1)
	if left_held and right_held:
		state.gap[i] = 0.0
		state.speed[i] = 0.0
		state.speed[i + 1] = 0.0
		return
	var hard := closing * spec.real_string
	var bounce := spec.bounce if hard > spec.dead_below else 0.0
	var left := state.speed[i]
	var right := state.speed[i + 1]
	state.angle[i] -= left * ago
	state.angle[i + 1] -= right * ago
	if left_held:
		right = left  # fingers are soft: they swallow the bounce
	elif right_held:
		left = right
	else:
		var middle := (left + right) * 0.5
		left = middle - closing * bounce * 0.5
		right = middle + closing * bounce * 0.5
	state.speed[i] = left
	state.speed[i + 1] = right
	state.angle[i] += left * ago
	state.angle[i + 1] += right * ago
	var were_apart := state.gap[i] > spec.apart
	state.gap[i] = 0.0
	var heard := hard * (PINCHED if left_held or right_held else 1.0)
	if were_apart and bounce > 0.0 and heard > state.click:
		state.click = heard
		state.click_at = i


## Balls can't share a place: what is left of an overlap is pushed out, away
## from a held ball.
static func _push_apart(state: CradleState, input: CradleInput) -> void:
	for again in CradleSpec.BALLS:
		var clear := true
		for i in CradleSpec.BALLS - 1:
			var over := state.angle[i] - state.angle[i + 1]
			if over <= 0.0:
				continue
			clear = false
			if input.held.has(i):
				state.angle[i + 1] += over
			elif input.held.has(i + 1):
				state.angle[i] -= over
			else:
				state.angle[i] -= over * 0.5
				state.angle[i + 1] += over * 0.5
		if clear:
			return
