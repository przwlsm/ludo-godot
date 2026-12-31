extends TestSuite
## The combination lock works as a real three-wheel lock (docs/lock-plan.md).

const FRAME := 1.0 / 90.0
const E := LockState.Event


func _spec() -> LockSpec:
	return LockSpec.from_dict(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/lock.json")))


## Turns the dial by so many marks, left counted as more.
func _turn(state: LockState, marks: float, spec: LockSpec) -> LockState:
	var steps := maxi(1, ceili(absf(marks) / 1.5))
	for i in steps:
		state = LockPhysics.step(state, marks * LockSpec.MARK / steps, NAN, spec, FRAME)
	return state


## Right to a number, passing it so many times first.
func _right_to(state: LockState, number: int, passes: int, spec: LockSpec) -> LockState:
	return _turn(state, -(fposmod(state.number() - number, LockSpec.MARKS) + passes * LockSpec.MARKS), spec)


func _left_to(state: LockState, number: int, passes: int, spec: LockSpec) -> LockState:
	return _turn(state, fposmod(number - state.number(), LockSpec.MARKS) + passes * LockSpec.MARKS, spec)


func _dialled(code: PackedInt32Array, spec: LockSpec, start := 0.0) -> LockState:
	var state := LockState.new()
	state.code = code
	state = _turn(state, start, spec)
	state = _right_to(state, code[0], 2, spec)
	state = _left_to(state, code[1], 1, spec)
	return _right_to(state, code[2], 0, spec)


func _pull(state: LockState, spec: LockSpec, seconds := 0.3) -> LockState:
	for i in roundi(seconds / FRAME):
		state = LockPhysics.step(state, 0.0, spec.travel, spec, FRAME)
	return state


func test_right_left_right_opens_every_code_from_anywhere() -> void:
	var spec := _spec()
	var random := RandomNumberGenerator.new()
	random.seed = 5
	for i in 40:
		var code := LockPhysics.code_from(random.randf(), random.randf(), random.randf())
		var state := _dialled(code, spec, random.randf_range(-90.0, 90.0))
		expect_eq(state.right, 3, "code %s" % [code])
		expect_true(_pull(state, spec).open)


func test_each_number_is_felt_in_turn() -> void:
	var spec := _spec()
	var state := LockState.new()
	state.code = PackedInt32Array([12, 28, 7])
	state = _right_to(state, 12, 2, spec)
	expect_eq(state.right, 1)
	state = _left_to(state, 28, 1, spec)
	expect_eq(state.right, 2)
	state = _right_to(state, 7, 0, spec)
	expect_eq(state.right, 3)


func test_the_wrong_way_does_not_open_it() -> void:
	var spec := _spec()
	var code := PackedInt32Array([12, 28, 7])
	for wrong: Callable in [
		func() -> LockState: return _dialled(PackedInt32Array([12, 28, 11]), spec),
		func() -> LockState: return _dialled(PackedInt32Array([16, 28, 7]), spec),
		func() -> LockState: return _right_to(LockState.new(), 7, 3, spec),
		func() -> LockState:
			# The second number without going past the first once.
			var state := _right_to(LockState.new(), 12, 2, spec)
			return _right_to(_left_to(state, 28, 0, spec), 7, 0, spec),
	]:
		var state: LockState = wrong.call()
		state.code = code
		state = LockPhysics.step(state, 0.0, NAN, spec, FRAME)
		state = _pull(state, spec)
		expect_false(state.open)
		expect_true(state.out <= spec.gives + 1e-6, "it only gives a little")


func test_it_springs_out_and_shuts() -> void:
	var spec := _spec()
	var state := _pull(_dialled(PackedInt32Array([3, 20, 9]), spec), spec)
	expect_eq(state.out, spec.travel)
	for i in 30:
		state = LockPhysics.step(state, NAN, NAN, spec, FRAME)
	expect_eq(state.out, spec.travel, "it stays out")
	var shut := 0
	for i in 30:
		state = LockPhysics.step(state, NAN, -0.006, spec, FRAME)
		shut += state.events.filter(func(event: Array) -> bool: return event[0] == E.SHUT).size()
	expect_eq(shut, 1)
	expect_true(not state.open and state.out == 0.0)


func test_a_flicked_dial_runs_on_and_stops() -> void:
	var spec := _spec()
	var state := LockState.new()
	for i in 10:
		state = LockPhysics.step(state, 20.0 * FRAME, NAN, spec, FRAME)
	var from := state.dial
	for i in 180:
		state = LockPhysics.step(state, NAN, NAN, spec, FRAME)
	expect_eq(state.speed, 0.0)
	expect_true(state.dial - from > 2.0 and state.dial - from < 12.0, "%.1f rad" % (state.dial - from))


func test_a_wheel_is_taken_along_once_a_turn() -> void:
	var spec := _spec()
	var state := _turn(LockState.new(), -100.0, spec)
	var takes := 0
	for i in 100:
		state = LockPhysics.step(state, LockSpec.MARK, NAN, spec, FRAME)
		takes += state.events.filter(func(event: Array) -> bool: return event[0] == E.TAKES).size()
	expect_eq(takes, 2, "first one wheel, a turn later the other")


func test_bad_numbers_are_refused() -> void:
	var spec := LockSpec.from_dict({"dial": {"forgives": NAN, "friction": "x"}, "shackle": [1]})
	expect_true(is_finite(spec.forgives) and is_finite(spec.friction))
	var state := LockPhysics.step(LockState.new(), 1e30, 1e30, spec, 9.0)
	expect_true(is_finite(state.dial) and is_finite(state.out))
	for wild: float in [-3.0, 0.0, 1.0, 50.0]:
		for one in LockPhysics.code_from(wild, wild, wild):
			expect_true(one >= 0 and one < LockSpec.MARKS)
