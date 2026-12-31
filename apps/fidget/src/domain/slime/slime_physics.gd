class_name SlimePhysics
extends RefCounted
## Moves the slime. A pull stretches it like rubber and is forgotten within half
## a second, as in the measured one; what is forgotten stays as flow. Slime can't
## be squeezed together, so what a finger pushes ahead comes back round its sides.
## Pure: a new state comes back.

const LONGEST := 0.05
const FASTEST := 0.7  # m/s
const LEAP := 0.004  # m the slime may move in one slice
const TRAIL := 0.005  # m between two dents a dragged finger leaves
const RISES := 0.16  # 1/s a bubble comes up
const FORGIVES := 0.0035  # m past a bubble's edge a finger still bursts it
const CREASES := 0.3  # share of a cell a piece may lie off from the middle of its neighbours
const SMOOTHS := 15  # rows looked after in one step


## `fingers`: touch id -> where it is (m).
static func step(state: SlimeState, fingers: Dictionary, spec: SlimeSpec, seconds: float) -> SlimeState:
	var next := state.copy()
	var time := clampf(seconds, 0.0, LONGEST)
	if time <= 0.0:
		return next
	_grasp(next, fingers, spec, time)
	_flow(next, spec, time)
	_settle(next, spec, time)
	return next


## A bubble starts to come up here.
static func with_bubble(state: SlimeState, at: Vector2, radius: float, spec: SlimeSpec) -> SlimeState:
	var next := state.copy()
	if next.bubbles.size() < SlimeSpec.BUBBLES and spec.free_at(at) > 0.9:
		for other in next.bubbles:
			if at.distance_to(Vector2(other.x, other.y)) < radius + other.z + 0.001:
				return next
		next.bubbles.append(Vector4(at.x, at.y, clampf(radius, 0.0005, 0.005), 0.0))
	return next


static func _grasp(next: SlimeState, fingers: Dictionary, spec: SlimeSpec, time: float) -> void:
	var known := {}
	for grab in next.grabs:
		if grab.held:
			known[grab.id] = true
			if not fingers.has(grab.id):
				grab.held = false
				next.events.append([SlimeState.Event.LEFT, grab.at, grab.press])
	for id: int in fingers:
		if not known.has(id):
			var grab := SlimeState.Grab.new()
			grab.id = id
			grab.at = _inside(fingers[id], spec)
			grab.trail = grab.at
			next.grabs.append(grab)
			next.events.append([SlimeState.Event.TOUCH, grab.at, 1.0])
	for grab in next.grabs:
		if grab.held:
			var way := (_inside(fingers[grab.id], spec) - grab.at).limit_length(FASTEST * time)
			var pull := (grab.pull + way) * exp(-time / spec.forgets)
			var goes := way
			if pull.length() > spec.tears:
				# It gives way: the finger slides on through it.
				goes = way * 0.45
				if grab.pull.length() < spec.tears * 0.995:
					next.events.append([SlimeState.Event.SLIP, grab.at, clampf(way.length() / time / 0.3, 0.0, 1.0)])
				pull = pull.limit_length(spec.tears)
			grab.pull = pull
			grab.speed = goes / time
			grab.at += way
			grab.press = lerpf(grab.press, 1.0, 1.0 - exp(-time * 26.0))
			grab.press_speed = 0.0
			grab.set_in = minf(grab.set_in + (grab.press - grab.set_in) * time / (spec.forgets * 2.5), 0.9)
			if grab.at.distance_to(grab.trail) > TRAIL:
				_leave_dent(next, grab.trail, 0.30 + 0.35 * grab.set_in, 0.8)
				grab.trail = grab.at
		else:
			var back := grab.pull * (1.0 - exp(-spec.recoils * time))
			grab.speed = -back / time
			grab.pull -= back
			grab.at -= back * spec.free_at(grab.at)
			var left := time
			while left > 0.0:
				var dt := minf(left, 0.004)
				left -= dt
				grab.press_speed += (-grab.press * spec.quiver * spec.quiver - grab.press_speed * 2.0 * spec.calm * spec.quiver) * dt
				grab.press += grab.press_speed * dt
	var stay: Array[SlimeState.Grab] = []
	for grab in next.grabs:
		if grab.held or absf(grab.press) > 0.01 or absf(grab.press_speed) > 0.5 or grab.pull.length() > 0.0001:
			stay.append(grab)
		elif grab.set_in > 0.03:
			_leave_dent(next, grab.at, grab.set_in, 1.0)
	next.grabs = stay


static func _flow(next: SlimeState, spec: SlimeSpec, time: float) -> void:
	var moving: Array[SlimeState.Grab] = []
	var most := 0.0
	for grab in next.grabs:
		if grab.speed.length() > 0.0005:
			moving.append(grab)
			most = maxf(most, grab.speed.length())
	if moving.is_empty():
		return
	var slices := clampi(ceili(most * time / LEAP), 1, 4)
	var dt := time / slices
	var a2 := spec.along * spec.along
	var far := a2 * 16.0
	var place := next.place
	for slice in slices:
		var share := (slice + 0.5) / slices
		for grab in moving:
			# The finger has gone from `from` to its place during this step.
			var middle := grab.at - (grab.speed * time * (1.0 - share) if grab.held else Vector2.ZERO)
			var go := grab.speed * dt
			for i in SlimeSpec.COUNT:
				var here := place[i]
				var off := here - middle
				var r2 := off.x * off.x + off.y * off.y
				if r2 < far:
					var g := 1.0 / (1.0 + r2 / a2)
					var g2 := g * g
					# The curl of (go x off) g^2: nothing is squeezed anywhere.
					var turn := (go.x * off.y - go.y * off.x) * -4.0 * g2 * g / a2
					var by := Vector2(go.x * g2 + turn * off.y, go.y * g2 - turn * off.x)
					var room_x := spec.half.x - absf(here.x)
					var room_y := spec.half.y - absf(here.y)
					var free := clampf(minf(room_x, room_y) * 125.0, 0.0, 1.0)
					place[i] = here + by * free * free * (3.0 - 2.0 * free)
	next.place = place
	_smooth_out(next, spec)
	for i in next.dents.size():
		var at := next.dents[i]
		var by := _carried(Vector2(at.x, at.y), moving, spec, time)
		next.dents[i] = Vector4(at.x + by.x, at.y + by.y, at.z, at.w)
	for i in next.bubbles.size():
		var at := next.bubbles[i]
		var by := _carried(Vector2(at.x, at.y), moving, spec, time)
		next.bubbles[i] = Vector4(at.x + by.x, at.y + by.y, at.z, at.w)


## Endless stirring would fold the net over itself. Where it creases, neighbours
## draw it smooth again, a few rows at a time.
static func _smooth_out(next: SlimeState, spec: SlimeSpec) -> void:
	var wide := SlimeSpec.COLUMNS
	var most := spec.half.x * 2.0 / (wide - 1) * CREASES
	var place := next.place
	for turn in SMOOTHS:
		next.row = next.row % (SlimeSpec.ROWS - 2) + 1
		var first := next.row * wide
		for i in range(first + 1, first + wide - 1):
			var off := (place[i - 1] + place[i + 1] + place[i - wide] + place[i + wide]) * 0.25 - place[i]
			if off.length_squared() > most * most:
				place[i] += off * 0.5
	next.place = place


## How far the moving fingers carry a thing that lies here.
static func _carried(here: Vector2, moving: Array[SlimeState.Grab], spec: SlimeSpec, time: float) -> Vector2:
	var a2 := spec.along * spec.along
	var sum := Vector2.ZERO
	for grab in moving:
		var off := here - grab.at
		var g := 1.0 / (1.0 + off.length_squared() / a2)
		var go := grab.speed * time
		var turn := (go.x * off.y - go.y * off.x) * -4.0 * g * g * g / a2
		sum += Vector2(go.x * g * g + turn * off.y, go.y * g * g - turn * off.x)
	return sum * spec.free_at(here)


static func _settle(next: SlimeState, spec: SlimeSpec, time: float) -> void:
	var level := exp(-spec.levels * time)
	var dents := PackedVector4Array()
	for dent in next.dents:
		if dent.z > 0.03:
			dents.append(Vector4(dent.x, dent.y, dent.z * level, dent.w))
	next.dents = dents
	var bubbles := PackedVector4Array()
	for bubble in next.bubbles:
		var burst := false
		for grab in next.grabs:
			if grab.held and bubble.w > 0.5 and grab.at.distance_to(Vector2(bubble.x, bubble.y)) < bubble.z + FORGIVES:
				burst = true
		if burst:
			next.events.append([SlimeState.Event.BURST, Vector2(bubble.x, bubble.y), bubble.z])
		else:
			bubbles.append(Vector4(bubble.x, bubble.y, bubble.z, minf(bubble.w + RISES * time, 1.0)))
	next.bubbles = bubbles


static func _leave_dent(next: SlimeState, at: Vector2, deep: float, wide: float) -> void:
	var weakest := -1
	for i in next.dents.size():
		var dent := next.dents[i]
		if at.distance_to(Vector2(dent.x, dent.y)) < TRAIL * 0.8:
			next.dents[i] = Vector4(dent.x, dent.y, minf(maxf(dent.z, deep) + 0.1, 1.0), dent.w)
			return
		if weakest < 0 or dent.z < next.dents[weakest].z:
			weakest = i
	var made := Vector4(at.x, at.y, deep, wide)
	if next.dents.size() < SlimeSpec.DENTS:
		next.dents.append(made)
	else:
		next.dents[weakest] = made


static func _inside(at: Vector2, spec: SlimeSpec) -> Vector2:
	var most := spec.half - Vector2.ONE * 0.004
	return at.clamp(-most, most) if at.is_finite() else Vector2.ZERO
