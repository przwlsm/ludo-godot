class_name BallsPhysics
extends RefCounted
## Moves the balls forward in time. Pure: a step returns a new state.

const SLICE := 1.0 / 500.0
## Enough for the slow show on the home page, at a third of the work.
const COARSE := 1.0 / 180.0
const LONGEST := 0.05
const ROUNDS := 3  # times a crowd of balls is sorted out in each slice


## `pull`: what draws the balls across the floor (m/s2). `held`: ball -> where a
## finger wants it. `fingers`: [where, how fast] of fingers that push balls aside.
static func step(state: BallsState, pull: Vector2, held: Dictionary, fingers: Array, spec: BallsSpec, seconds: float, slice_time := SLICE) -> BallsState:
	var next := state.copy()
	var time := clampf(seconds, 0.0, LONGEST)
	if time <= 0.0:
		return next
	var slices := maxi(1, ceili(time / slice_time))
	var dt := time / slices
	var gain := pull * BallsSpec.ROLLING * dt
	var rub := spec.resistance * 9.81 * BallsSpec.ROLLING * dt
	var keep := exp(-spec.drag * dt)
	var pairs := _near_each_other(state, pull, held, fingers, spec, time)
	for slice in slices:
		for i in BallsSpec.COUNT:
			if held.has(i):
				var way: Vector2 = held[i] - next.place[i]
				next.speed[i] = (way * spec.follow).limit_length(spec.top_speed)
			else:
				next.speed[i] = (next.speed[i] + gain).move_toward(Vector2.ZERO, rub) * keep
			next.place[i] += next.speed[i] * dt
		for turn in ROUNDS:
			var touched := _meet_each_other(next, pairs, held, spec)
			_meet_fingers(next, held, fingers, spec)
			_meet_the_rim(next, spec)
			if not touched and fingers.is_empty():
				break
	for i in BallsSpec.COUNT:
		var rolled := next.place[i] - state.place[i]
		if rolled.length_squared() > 1e-14:
			next.turn[i] = (Quaternion(Vector3(-rolled.y, rolled.x, 0.0).normalized(), rolled.length() / spec.radius) * next.turn[i]).normalized()
	return next


## The pairs that could meet during this step; the others need no looking at.
static func _near_each_other(state: BallsState, pull: Vector2, held: Dictionary, fingers: Array, spec: BallsSpec, time: float) -> Array[Vector2i]:
	var fastest := state.fastest() + pull.length() * time
	if not held.is_empty() or not fingers.is_empty():
		fastest = maxf(fastest, spec.top_speed)
	var least := spec.radius * 2.2 + 2.0 * fastest * time
	var pairs: Array[Vector2i] = []
	for i in BallsSpec.COUNT:
		for j in range(i + 1, BallsSpec.COUNT):
			if state.place[i].distance_squared_to(state.place[j]) < least * least:
				pairs.append(Vector2i(i, j))
	return pairs


## False when no two balls met.
static func _meet_each_other(state: BallsState, pairs: Array[Vector2i], held: Dictionary, spec: BallsSpec) -> bool:
	var least := spec.radius * 2.0
	var too_near := least * least
	var touched := false
	for pair in pairs:
		var i := pair.x
		var j := pair.y
		var way := state.place[j] - state.place[i]
		var far := way.length_squared()
		if far >= too_near:
			continue
		touched = true
		far = sqrt(far)
		way = way / far if far > 1e-6 else Vector2.RIGHT
		# A held ball gives way half as easily as a free one.
		var share := 0.5
		if held.has(i) != held.has(j):
			share = 0.0 if held.has(i) else 1.0
		var deep := least - far
		state.place[i] -= way * deep * share
		state.place[j] += way * deep * (1.0 - share)
		var closing := (state.speed[i] - state.speed[j]).dot(way)
		if closing <= 0.0:
			continue
		var kick := closing * (1.0 + (spec.bounce if closing > spec.dead_below else 0.0))
		state.speed[i] -= way * kick * share
		state.speed[j] += way * kick * (1.0 - share)
		if closing > spec.dead_below:
			state.hits.append([BallsState.Hit.BALL, closing, (state.place[i] + state.place[j]) * 0.5])
	return touched


static func _meet_fingers(state: BallsState, held: Dictionary, fingers: Array, spec: BallsSpec) -> void:
	for finger: Array in fingers:
		for i in BallsSpec.COUNT:
			if held.has(i):
				continue
			var way: Vector2 = state.place[i] - finger[0]
			var far := way.length()
			if far >= spec.radius + spec.finger:
				continue
			way = way / far if far > 1e-6 else Vector2.UP
			state.place[i] = finger[0] + way * (spec.radius + spec.finger)
			var closing: float = (finger[1] - state.speed[i]).dot(way)
			if closing > 0.0:
				state.speed[i] += way * closing


static func _meet_the_rim(state: BallsState, spec: BallsSpec) -> void:
	var room := spec.room()
	for i in BallsSpec.COUNT:
		for axis in 2:
			var over: float = absf(state.place[i][axis]) - room[axis]
			if over <= 0.0:
				continue
			var side := signf(state.place[i][axis])
			var at := state.place[i]
			at[axis] = room[axis] * side
			state.place[i] = at
			var fast := state.speed[i]
			var closing: float = fast[axis] * side
			if closing > 0.0:
				fast[axis] = -closing * side * (spec.rim_bounce if closing > spec.dead_below else 0.0)
				state.speed[i] = fast
				if closing > spec.dead_below:
					state.hits.append([BallsState.Hit.RIM, closing, at])
