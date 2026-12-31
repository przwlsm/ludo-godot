class_name FerroPhysics
extends RefCounted
## Moves the magnetic liquid forward in time. Pure: a step returns a new state.
## Nothing here says where a spike goes: magnetised lumps push each other apart
## while the magnet draws them in, and the pattern is what comes of it.

const SLICE := 0.0038
const LONGEST := 0.034
const LOOK_AGAIN := 5  # steps between looking for neighbours
const HARDEST := 140.0  # m/s2
const LEAN := 0.0036  # m at the tip, most


## `magnets`: [where, how near 0..1]. `slope`: gravity along the dish (m/s2).
static func step(state: FerroState, magnets: Array, slope: Vector2, spec: FerroSpec, seconds: float) -> FerroState:
	var next := state.copy()
	var time := clampf(seconds, 0.0, LONGEST)
	if time <= 0.0:
		return next
	next.pairs_age += 1
	if next.pairs_age >= LOOK_AGAIN:
		_look_round(next, spec)
	var slices := maxi(1, ceili(time / SLICE))
	var dt := time / slices
	var keep := exp(-spec.drag * dt)
	var downhill := slope * spec.slide
	var place := next.place
	var speed := next.speed
	var tall := next.tall
	var grow := next.grow
	var force := PackedVector2Array()
	force.resize(FerroSpec.COUNT)
	var field := PackedFloat32Array()
	field.resize(FerroSpec.COUNT)
	var stiff := spec.quiver * spec.quiver
	var settle := 2.0 * spec.calm * spec.quiver
	var room := spec.half - Vector2.ONE * (spec.corner + 0.0012)
	var round_off := spec.corner
	for slice in slices:
		for i in FerroSpec.COUNT:
			var drawn := downhill
			var sum := 0.0
			for magnet: Array in magnets:
				var way: Vector2 = magnet[0] - place[i]
				var x2 := way.length_squared() / (spec.deep * spec.deep)
				var near: float = magnet[1]
				drawn += way * (spec.pull * near / (spec.deep * (1.0 + x2) * (1.0 + x2)))
				sum += near * pow(1.0 + x2, -1.5)
			force[i] = drawn
			field[i] = minf(sum, 1.0)
		var k := 0
		while k < next.pairs.size():
			var i := next.pairs[k]
			var j := next.pairs[k + 1]
			k += 2
			var way := place[j] - place[i]
			var far := maxf(way.length(), 0.0002)
			var both := (field[i] + field[j]) * 0.5
			var rest := lerpf(spec.apart, spec.apart_magnetised, both)
			if far >= rest * 1.9:
				continue
			var hard: float
			if far < rest:
				var q := rest / far
				hard = -minf(spec.push * (q * q * q - 1.0), HARDEST)
			else:
				# Surface tension: strongest a little beyond where they rest.
				var t := (far - rest) / (rest * 0.9)
				hard = spec.hold * (1.0 - 0.6 * both) * 4.0 * t * (1.0 - t)
			var act := way * (hard / far)
			force[i] += act
			force[j] -= act
		for i in FerroSpec.COUNT:
			speed[i] = (speed[i] + force[i] * dt) * keep
			var at := place[i] + speed[i] * dt
			var beyond := at.abs() - room
			if beyond.x > 0.0 or beyond.y > 0.0:
				var out := beyond.max(Vector2.ZERO)
				var over := out.length() - round_off
				if over > 0.0:
					var wall := out.normalized() * at.sign()
					at -= wall * over
					speed[i] -= wall * maxf(speed[i].dot(wall), 0.0)
			place[i] = at
			var goal := spec.spike(field[i])
			var before := tall[i]
			grow[i] += ((goal - before) * stiff - grow[i] * settle) * dt
			tall[i] = maxf(before + grow[i] * dt, 0.0)
			if before < 0.4 and tall[i] >= 0.4:
				next.risen += 1
	next.place = place
	next.speed = speed
	next.tall = tall
	next.grow = grow
	for i in FerroSpec.COUNT:
		var out := Vector2.ZERO
		for magnet: Array in magnets:
			out += (place[i] - magnet[0]) / spec.deep * (magnet[1] * spec.field(place[i].distance_to(magnet[0])))
		# A moving spike trails behind its foot.
		var goal := (out * 2.6 * LEAN - speed[i] * 0.012).limit_length(LEAN)
		next.lean[i] = next.lean[i].lerp(goal, 1.0 - exp(-time * 28.0))
	return next


static func _look_round(state: FerroState, spec: FerroSpec) -> void:
	var least := maxf(spec.apart, spec.apart_magnetised) * 2.3
	least *= least
	var pairs := PackedInt32Array()
	var place := state.place
	for i in FerroSpec.COUNT:
		var here := place[i]
		for j in range(i + 1, FerroSpec.COUNT):
			if here.distance_squared_to(place[j]) < least:
				pairs.append(i)
				pairs.append(j)
	state.pairs = pairs
	state.pairs_age = 0
