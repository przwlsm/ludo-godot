extends TestSuite
## The lid, the wheel and the flame behave as the measured lighter does
## (docs/lighter-plan.md).

const FRAME := 1.0 / 90.0
const E := LighterState.Event


func _spec() -> LighterSpec:
	return LighterSpec.from_dict(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/lighter.json")))


func _opened() -> LighterState:
	var state := LighterState.new()
	state.angle = LighterSpec.OPENS_TO
	return state


## Runs in thousandths of a second and gives back [[event, ms, hard], ...].
func _watch(state: LighterState, flick: int, spec: LighterSpec, ms: int) -> Array:
	var seen := []
	for i in ms:
		state = LighterPhysics.step(state, NAN, flick, NAN, spec, 0.001)
		for event: Array in state.events:
			seen.append([event[0], i, event[1]])
			if event[0] == E.SLIP:
				flick = 0
	return seen


func test_it_stays_shut_and_stays_open() -> void:
	var spec := _spec()
	for state: LighterState in [LighterState.new(), _opened()]:
		var from := state.angle
		for i in 90:
			state = LighterPhysics.step(state, NAN, 0, NAN, spec, FRAME)
		expect_true(absf(state.angle - from) < 0.001 and state.speed == 0.0 and state.events.is_empty())


func test_a_flick_opens_it_as_quickly_as_the_recording() -> void:
	# There the cam ticks and the lid clangs about 44 ms later.
	var seen := _watch(LighterState.new(), 1, _spec(), 300)
	expect_eq(seen[0][0], E.SLIP)
	expect_eq(seen[1][0], E.OPENED)
	var between: int = seen[1][1] - seen[0][1]
	expect_true(between > 25 and between < 60, "%d ms" % between)


func test_it_shuts_with_two_knocks_as_in_the_recording() -> void:
	# The lid lands, bounces and lands again about 12 ms later.
	var seen := _watch(_opened(), -1, _spec(), 400).filter(func(one: Array) -> bool: return one[0] == E.SHUT)
	expect_true(seen.size() >= 2, "%d knocks" % seen.size())
	var between: int = seen[1][1] - seen[0][1]
	expect_true(between >= 7 and between <= 20, "%d ms" % between)
	expect_true(seen[1][2] < seen[0][2] * 0.35)


func test_let_go_early_it_falls_shut_and_late_it_springs_open() -> void:
	var spec := _spec()
	for pair: Array in [[spec.slips - 0.1, 0.0], [spec.slips + 0.1, LighterSpec.OPENS_TO]]:
		var state := LighterState.new()
		for i in 60:
			state = LighterPhysics.step(state, pair[0], 0, NAN, spec, FRAME)
		expect_true(absf(state.angle - pair[0]) < 0.08, "a finger holds it at %.2f" % state.angle)
		for i in 40:
			state = LighterPhysics.step(state, NAN, 0, NAN, spec, FRAME)
		expect_true(absf(state.angle - pair[1]) < 0.001)


func test_a_quick_roll_lights_it_and_a_slow_one_does_not() -> void:
	var spec := _spec()
	var slow := _opened()
	for i in 90:
		slow = LighterPhysics.step(slow, NAN, 0, -spec.lights * 0.7, spec, FRAME)
	expect_false(slow.lit)
	var quick := _opened()
	for i in 12:
		quick = LighterPhysics.step(quick, NAN, 0, -70.0, spec, FRAME)
	expect_true(quick.lit)
	for i in 60:
		quick = LighterPhysics.step(quick, NAN, 0, NAN, spec, FRAME)
	expect_true(quick.flame > 0.95 and quick.wheel_speed == 0.0)


func test_a_shut_lighter_cannot_be_lit_and_the_lid_puts_it_out() -> void:
	var spec := _spec()
	var shut := LighterState.new()
	for i in 30:
		shut = LighterPhysics.step(shut, NAN, 0, -90.0, spec, FRAME)
	expect_false(shut.lit)
	var burning := _opened()
	burning.lit = true
	burning.flame = 1.0
	for i in 45:
		burning = LighterPhysics.step(burning, NAN, -1 if burning.is_open(spec) else 0, NAN, spec, FRAME)
	expect_false(burning.lit)
	expect_true(burning.flame < 0.02 and burning.angle == 0.0)


func test_the_flame_flickers_as_often_as_one_its_size() -> void:
	var puffs := _spec().puffs()
	expect_true(puffs > 12.0 and puffs < 20.0, "%.1f Hz" % puffs)


func test_bad_numbers_are_refused() -> void:
	var spec := LighterSpec.from_dict({"lid": {"spring": INF, "slips": "x", "bounce": 7}, "wheel": 3, "flame": {"tall": -1}})
	expect_true(is_finite(spec.spring) and spec.slips == 0.61 and spec.bounce <= 0.6 and spec.tall >= 0.005)
	var state := _opened()
	state = LighterPhysics.step(state, NAN, 0, 1e30, spec, 5.0)
	expect_true(is_finite(state.wheel) and is_finite(state.angle))
