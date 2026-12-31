class_name WaterPhysics
extends RefCounted
## Candles on water: they bob, drift, lean on passing rings, meet and part. The
## rings themselves are worked out beforehand (tools/make_ripple.py); here they
## only start, grow old and push. Pure: a new state comes back.

const LONGEST := 0.05
const FINEST := 1.0 / 120.0
const STIR := 0.020  # m round a finger that goes along with it
const HOLDS := 14.0  # 1/s a held candle follows the finger
const SINKS := 0.004  # m under a finger
const SOFT := 900.0  # 1/s2 two touching candles push apart
const BUMP := 0.012  # m/s that can be heard
const LAPS := 0.018  # rad of lean that laps at the wall
const LEANS := 2.4  # Hz a candle rocks


## `fingers`: touch id -> where (m). `level`: how the resting water would lean in
## this dish (rad), as the phone is tilted. `jerk`: the push on the dish (m/s2).
static func step(state: WaterState, fingers: Dictionary, level: Vector2, jerk: Vector2, spec: WaterSpec, seconds: float) -> WaterState:
	var next := state.copy()
	var time := clampf(seconds, 0.0, LONGEST)
	if time <= 0.0 or not level.is_finite() or not jerk.is_finite():
		return next
	var stirs := _touch(next, fingers, spec, time)
	var slices := ceili(time / FINEST)
	for i in slices:
		_slosh(next, level, jerk, spec, time / slices)
		_float(next, fingers, stirs, level, spec, time / slices)
		_meet(next, spec, time / slices)
	_age(next, spec, time)
	return next


## A ring starts here; `strength` is the depth of the dent (mm).
static func with_ring(state: WaterState, at: Vector2, strength: float) -> WaterState:
	var next := state.copy()
	_ring(next, at, strength)
	return next


## A finger comes down on a candle, or beside one into the water.
static func _touch(next: WaterState, fingers: Dictionary, spec: WaterSpec, time: float) -> Array:
	var stirs := []
	for id: int in next.fingers.keys():
		if not fingers.has(id):
			var at: Vector2 = next.fingers[id][0]
			next.fingers.erase(id)
			var let_go := false
			for candle in next.candles:
				if candle.held == id:
					candle.held = -1
					let_go = true
			next.events.append([WaterState.Event.LEFT, at, 0.3 if let_go else 1.0])
			_ring(next, at, spec.dent * (0.35 if let_go else 0.6))
	for id: int in fingers:
		var at: Vector2 = fingers[id]
		if not at.is_finite():
			continue
		if not next.fingers.has(id):
			next.fingers[id] = [at, at]
			var on := -1
			for i in next.candles.size():
				if next.candles[i].held < 0 and next.candles[i].at.distance_to(at) < spec.wide * 1.1:
					on = i
			if on >= 0:
				next.candles[on].held = id
				next.candles[on].rise -= 0.05
			next.events.append([WaterState.Event.TOUCH, at, 0.5 if on >= 0 else 1.0])
			_ring(next, at, spec.dent * (0.5 if on >= 0 else 1.0))
			continue
		var way: Vector2 = at - next.fingers[id][0]
		next.fingers[id][0] = at
		var speed := (way / time).limit_length(1.0)
		var holds := next.candles.any(func(c: WaterState.Candle) -> bool: return c.held == id)
		if not holds and speed.length() > 0.005:
			stirs.append([at, speed])
		if at.distance_to(next.fingers[id][1]) > spec.every:
			next.fingers[id][1] = at
			var much := clampf(speed.length() / 0.3, 0.1, 1.0)
			_ring(next, at, spec.dent * spec.drag * much * (0.4 if holds else 1.0))
			next.events.append([WaterState.Event.STIR, at, much])
	return stirs


static func _slosh(next: WaterState, level: Vector2, jerk: Vector2, spec: WaterSpec, dt: float) -> void:
	var turn := TAU * spec.slosh
	var goal := (level * spec.slosh_follows - jerk / WaterSpec.GRAVITY * 0.5).limit_length(spec.slosh_most)
	var before := next.slosh
	next.slosh_speed += ((goal - next.slosh) * turn * turn - next.slosh_speed * 2.0 / spec.slosh_fades) * dt
	next.slosh = (next.slosh + next.slosh_speed * dt).limit_length(spec.slosh_most)
	# Each time the water turns back at a wall it laps there.
	var off := before - goal
	var was := off.dot(next.slosh_speed)
	var now := (next.slosh - goal).dot(next.slosh_speed)
	if was < 0.0 and now >= 0.0:
		var swing := next.slosh_speed.length() / turn
		if swing > LAPS:
			next.events.append([WaterState.Event.LAP, next.slosh_speed.normalized() * spec.half.x, clampf(swing / spec.slosh_most, 0.0, 1.0)])


static func _float(next: WaterState, fingers: Dictionary, stirs: Array, level: Vector2, spec: WaterSpec, dt: float) -> void:
	var bobs := TAU * spec.bob
	var rocks := TAU * LEANS
	for candle in next.candles:
		var lift := next.slosh.dot(candle.at)
		candle.rise += ((lift - candle.high) * bobs * bobs - candle.rise * 2.0 * spec.bob_drag) * dt
		candle.lean_speed += ((next.slosh - candle.lean) * rocks * rocks - candle.lean_speed * 5.0) * dt
		candle.lean = (candle.lean + candle.lean_speed * dt).limit_length(0.3)
		if candle.held >= 0 and fingers.has(candle.held):
			var to: Vector2 = fingers[candle.held]
			var want := ((to - candle.at) * HOLDS).limit_length(0.5)
			candle.speed = candle.speed.lerp(want, 1.0 - exp(-dt * 25.0))
			candle.rise += (lift - SINKS - candle.high) * bobs * bobs * dt
			candle.rise *= exp(-dt * 14.0)
		else:
			# Leaning water runs back to where it is level, and takes them along.
			candle.speed += (level * spec.slosh_follows - next.slosh) * WaterSpec.GRAVITY * 0.35 * dt
			for stir: Array in stirs:
				var near := exp(-candle.at.distance_squared_to(stir[0]) / pow(STIR + spec.wide, 2.0) * 1.5)
				candle.speed += (stir[1] - candle.speed) * minf(spec.stream * near * dt, 1.0)
			candle.speed *= exp(-spec.drift * (1.0 + candle.speed.length() * 25.0) * dt)
		candle.high += candle.rise * dt
		candle.at += candle.speed * dt
		var bent := (-candle.speed * 6.0).limit_length(1.0)
		candle.flame = candle.flame.lerp(bent, 1.0 - exp(-dt * 9.0))
		candle.shiver = maxf(candle.shiver * exp(-dt * 2.2), minf(candle.speed.length() * 4.0, 1.0))


## Candles pull each other together over the last few millimetres, bend the
## water away from the wall, and never lie over each other.
static func _meet(next: WaterState, spec: WaterSpec, dt: float) -> void:
	var clings := 1.7e-4 / spec.weight
	for i in next.candles.size():
		var one := next.candles[i]
		for j in range(i + 1, next.candles.size()):
			var other := next.candles[j]
			var way := other.at - one.at
			var gap := way.length() - spec.wide * 2.0
			if gap > 0.025:
				continue
			way = way.normalized() if way.length() > 0.0001 else Vector2.RIGHT
			var closing := (one.speed - other.speed).dot(way)
			var pull := clings * exp(-maxf(gap, 0.0) / WaterSpec.CLINGS)
			if gap < 0.0:
				pull = gap * SOFT
				one.at += way * gap * 0.5
				other.at -= way * gap * 0.5
				if closing > 0.0:
					one.speed -= way * closing * 0.62
					other.speed += way * closing * 0.62
					if closing > BUMP:
						next.events.append([WaterState.Event.CANDLES, (one.at + other.at) * 0.5, clampf(closing / 0.15, 0.0, 1.0)])
			one.speed += way * pull * dt * 0.5
			other.speed -= way * pull * dt * 0.5
		var gap := spec.room(one.at) - spec.wide
		if gap < 0.02:
			var out := spec.to_wall(one.at)
			one.speed -= out * clings * 0.5 * exp(-maxf(gap, 0.0) / WaterSpec.CLINGS) * dt
			if gap < 0.0:
				one.at += out * gap
				var into := one.speed.dot(out)
				if into > 0.0:
					one.speed -= out * into * 1.3
					if into > BUMP:
						next.events.append([WaterState.Event.WALL, one.at, clampf(into / 0.15, 0.0, 1.0)])


## A ring that reaches a candle lifts it, rocks it and nudges it on.
static func _age(next: WaterState, spec: WaterSpec, time: float) -> void:
	var kept := PackedVector4Array()
	for ring in next.rings:
		var from := Vector2(ring.x, ring.y)
		var before := ring.z * WaterSpec.RING_SPEED
		var now := before + time * WaterSpec.RING_SPEED
		for candle in next.candles:
			var far := candle.at.distance_to(from)
			if candle.held < 0 and far > before and far <= now and far > 0.001:
				var push := ring.w * exp(-far / 0.07)
				var way := (candle.at - from) / far
				candle.rise += 0.010 * push
				candle.lean_speed += way * 0.9 * push
				candle.speed += way * 0.008 * push
				candle.shiver = maxf(candle.shiver, 0.35 * push)
		if ring.z + time < WaterSpec.RING_LASTS:
			kept.append(Vector4(ring.x, ring.y, ring.z + time, ring.w))
	next.rings = kept
	for candle in next.candles:
		# One that drops back throws a ring of its own.
		if candle.held < 0 and candle.rise > 0.028 and candle.high < 0.0:
			candle.rise *= 0.8
			_ring(next, candle.at, spec.dent * 0.5)


static func _ring(next: WaterState, at: Vector2, strength: float) -> void:
	if strength <= 0.01:
		return
	var ring := Vector4(at.x, at.y, 0.0, minf(strength, 2.0))
	if next.rings.size() < WaterSpec.MOST_RINGS:
		next.rings.append(ring)
		return
	var weakest := 0
	for i in next.rings.size():
		if next.rings[i].w * exp(-next.rings[i].z * 3.0) < next.rings[weakest].w * exp(-next.rings[weakest].z * 3.0):
			weakest = i
	next.rings[weakest] = ring
