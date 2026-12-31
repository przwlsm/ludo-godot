class_name LockPhysics
extends RefCounted
## Turns the dial and the wheels it takes along, as in a real lock: right twice
## round to the first number, left past it once to the second, right to the third.
## Then every wheel's gap stands under the bolt. Pure: a new state comes back.

const LONGEST := 0.1
const SLICE := 0.001
const FASTEST := 40.0  # rad/s


## Three numbers well apart, from any random source: 0..1 each.
static func code_from(a: float, b: float, c: float) -> PackedInt32Array:
	var marks := LockSpec.MARKS
	var one := clampi(int(a * marks), 0, marks - 1)
	# Further apart than 32 marks, setting one number would disturb the one before.
	var two := (one + 6 + clampi(int(b * 27.0), 0, 26)) % marks
	var three := (two + 6 + clampi(int(c * 27.0), 0, 26)) % marks
	return PackedInt32Array([one, two, three])


## `turned`: how far a finger turned the dial in this step (rad), NAN when none
## holds it. `pull`: how far out a finger holds the shackle (m), NAN for nowhere.
static func step(state: LockState, turned: float, pull: float, spec: LockSpec, seconds: float) -> LockState:
	var next := state.copy()
	var time := clampf(seconds, 0.0, LONGEST)
	if time <= 0.0:
		return next
	var by := 0.0
	if is_nan(turned):
		next.speed *= exp(-spec.drag * time)
		next.speed = move_toward(next.speed, 0.0, spec.friction * time)
		by = next.speed * time
	else:
		by = clampf(turned, -FASTEST * time, FASTEST * time)
		next.speed = lerpf(next.speed, by / time, 1.0 - exp(-25.0 * time))
	_turn(next, by, absf(by) / time, spec)
	_judge(next, spec)
	var slices := ceili(time / SLICE)
	for i in slices:
		_shackle(next, pull, spec, time / slices)
	return next


static func _turn(next: LockState, by: float, fast: float, spec: LockSpec) -> void:
	var before := next.dial
	next.dial += by
	var marks := absi(roundi(next.dial / LockSpec.MARK) - roundi(before / LockSpec.MARK))
	if marks > 0:
		next.events.append([LockState.Event.MARK, fast])
	# Each wheel lags behind the one before it by up to its slack.
	var second := clampf(next.second, next.dial, next.dial + spec.slack)
	var first := clampf(next.first, second, second + spec.slack)
	if second != next.second and not _took(before, next.second, by, spec):
		next.events.append([LockState.Event.TAKES, fast])
	if first != next.first and not _took(next.second, next.first, by, spec):
		next.events.append([LockState.Event.TAKES, fast])
	next.second = second
	next.first = first


## Whether this wheel already leaned on the one behind it, in this direction.
static func _took(driver: float, wheel: float, by: float, spec: LockSpec) -> bool:
	return absf(wheel - driver - (0.0 if by > 0.0 else spec.slack)) < 1e-4


static func _judge(next: LockState, spec: LockSpec) -> void:
	var most := spec.forgives * LockSpec.MARK
	var ok_first := _off(next.first, next.code[0] * LockSpec.MARK + 2.0 * spec.slack) <= most
	var ok_second := _off(next.second, next.code[1] * LockSpec.MARK) <= most
	var ok_third := _off(next.dial, next.code[2] * LockSpec.MARK) <= most
	var right := 0
	if ok_first:
		right = 1
		if ok_second:
			right = 3 if ok_third else 2
	if right > next.right and not next.open:
		next.events.append([LockState.Event.GATE, float(right)])
	next.right = right


static func _shackle(next: LockState, pull: float, spec: LockSpec, dt: float) -> void:
	if not next.open:
		var give := clampf(pull, 0.0, spec.gives) if not is_nan(pull) else 0.0
		if not is_nan(pull) and pull > spec.gives:
			if next.right == 3:
				next.open = true
				next.out_speed = 0.25
			elif next.out < spec.gives * 0.9:
				next.events.append([LockState.Event.HELD, 1.0])
		if not next.open:
			next.out = move_toward(next.out, give, 0.25 * dt)
			return
	var push := spec.spring - next.out_speed * 12.0
	if not is_nan(pull):
		push += clampf((pull - next.out) * 9000.0 - next.out_speed * 150.0, -120.0, 120.0)
	next.out_speed += push * dt
	next.out += next.out_speed * dt
	if next.out >= spec.travel:
		next.out = spec.travel
		if next.out_speed > 0.05:
			next.events.append([LockState.Event.OPENED, next.out_speed])
			next.out_speed *= -0.25
		else:
			next.out_speed = 0.0
	elif next.out <= 0.0:
		next.events.append([LockState.Event.SHUT, absf(next.out_speed)])
		next.out = 0.0
		next.out_speed = 0.0
		next.open = false


static func _off(angle: float, wanted: float) -> float:
	return absf(wrapf(angle - wanted, -PI, PI))
