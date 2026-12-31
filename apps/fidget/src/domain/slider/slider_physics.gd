class_name SliderPhysics
extends RefCounted
## Moves the upper plate forward in time. Pure: a step returns a new state.
##
## Every magnet pulls on the ones under it; friction, a soft thumb and the
## plate's own weight do the rest. Nothing here says "snap now", and it goes
## sideways, slantwise and round as freely as along.

const SLICE := 1.0 / 1500.0
const LONGEST := 0.05
const STILL := 0.0005  # m/s
const TWIST_MOST := 0.35
## Slower passes than this (m/s) make no sound worth telling.
const QUIET := 0.02


static func step(state: SliderState, grips: Array[SliderGrip], spec: SliderSpec, seconds: float) -> SliderState:
	var next := state.copy()
	var time := clampf(seconds, 0.0, LONGEST)
	if time <= 0.0 or (grips.is_empty() and is_calm(state, spec)):
		return next
	var slices := maxi(1, ceili(time / SLICE))
	var dt := time / slices
	var mass := spec.mass()
	var inertia := spec.inertia()
	var arm := spec.arm()
	for i in slices:
		var pulls := pull(next.place, next.angle, spec)
		var force := Vector2(pulls.x, pulls.y) - next.speed * spec.drag
		var twist := pulls.z - next.spin * spec.drag * arm * arm
		for grip in grips:
			var from_middle := grip.on_plate.rotated(next.angle)
			var finger := grip.was_at.lerp(grip.at, float(i + 1) / slices)
			var slip := (grip.at - grip.was_at) / time - next.speed - from_middle.orthogonal() * -next.spin
			var push := ((finger - next.place - from_middle) * spec.thumb + slip * spec.thumb_calm).limit_length(spec.thumb_most)
			var ahead := push.dot(grip.way)
			if ahead < -spec.thumb_skin:
				push -= grip.way * (ahead + spec.thumb_skin)
			force += push
			twist += from_middle.cross(push) - next.angle * spec.thumb_twist
		next.speed += force / mass * dt
		next.spin += twist / inertia * dt
		# Friction only ever stops the plate; it never pushes it.
		var rub := spec.friction * maxf(pulls.w, 0.0) * dt
		# It is shared between sliding and twisting: a plate on the move turns easily.
		var sliding := next.speed.length()
		var twisting := absf(next.spin) * arm
		var both := maxf(sqrt(sliding * sliding + twisting * twisting), 1e-9)
		next.speed = next.speed.move_toward(Vector2.ZERO, rub / mass * sliding / both)
		next.spin = move_toward(next.spin, 0.0, rub * arm / inertia * twisting / both)
		var before := next.place
		next.place = spec.inside(before + next.speed * dt)
		next.angle = clampf(next.angle + next.spin * dt, -TWIST_MOST, TWIST_MOST)
		_watch(next, before.y / spec.pitch + 0.5, next.place.y / spec.pitch + 0.5, absf(next.speed.y))
		_watch(next, before.x / spec.across, next.place.x / spec.across, absf(next.speed.x))
	return next


## Nothing moves, and the magnets' pull is less than what friction holds.
static func is_calm(state: SliderState, spec: SliderSpec) -> bool:
	if state.speed.length() > STILL or absf(state.spin) > 0.02:
		return false
	var pulls := pull(state.place, state.angle, spec)
	var holds := spec.friction * pulls.w
	return Vector2(pulls.x, pulls.y).length() <= holds and absf(pulls.z) <= holds * spec.arm()


## What all magnets together do to the plate: x and y (N), twist (N m), and how
## hard they press the plates together, its weight included (N).
static func pull(place: Vector2, angle: float, spec: SliderSpec) -> Vector4:
	var side := Vector2.ZERO
	var twist := 0.0
	var down := 0.0
	var last := SliderSpec.SIDE.size() - 1
	for column in SliderSpec.COLUMNS:
		for row in SliderSpec.ROWS:
			var on_plate := Vector2((column - 0.5) * spec.across, (row - 1.0) * spec.pitch).rotated(angle)
			var at := place + on_plate
			# Only the rows just below and above it are near enough to matter.
			var under := clampi(floori(at.y / spec.pitch + 1.5), 0, SliderSpec.BASE_ROWS - 2)
			var force := Vector2.ZERO
			for other in SliderSpec.COLUMNS:
				var aside := (other - 0.5) * spec.across - at.x
				if absf(aside) >= last * SliderSpec.FORCE_STEP:
					continue
				for k in 2:
					var way := Vector2(aside, (under + k - 1.5) * spec.pitch - at.y)
					var far := way.length()
					var share := far / SliderSpec.FORCE_STEP
					var i := int(share)
					if i >= last:
						continue
					share -= i
					down += lerpf(SliderSpec.DOWN[i], SliderSpec.DOWN[i + 1], share)
					if far > 1e-7:
						force += way * (lerpf(SliderSpec.SIDE[i], SliderSpec.SIDE[i + 1], share) / far)
			side += force
			twist += on_plate.cross(force)
	return Vector4(side.x, side.y, twist, 0.0) * spec.strength + Vector4(0.0, 0.0, 0.0, down * spec.strength + spec.mass() * 9.81)


## `from` and `to` in resting places: whole numbers are seats, halves ridges.
static func _watch(state: SliderState, from: float, to: float, fast: float) -> void:
	if fast < QUIET:
		return
	var seat := roundf(to)
	if seat != roundf(from):
		state.passed.append([SliderState.Event.RIDGE, fast])
	elif (from - seat) * (to - seat) < 0.0 or (to == seat and from != seat):
		state.passed.append([SliderState.Event.SEAT, fast])
