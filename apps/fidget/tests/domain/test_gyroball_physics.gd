extends TestSuite
## The gyro ball against numbers measured in a real one's sound.

const FRAME := 1.0 / 90.0

var _spec := GyroballSpec.new()


func _run(state: GyroballState, seconds: float, circling := 0.0, effort := 0.0, braked := false) -> GyroballState:
	for i in roundi(seconds / FRAME):
		state = GyroballPhysics.step(state, circling, effort, braked, _spec, FRAME)
	return state


func _turning(turns: float) -> GyroballState:
	return GyroballPhysics.with_push(GyroballState.new(), turns * TAU, _spec)


func test_it_runs_down_as_the_real_one_does() -> void:
	# In the film 104 turns a second become 72 in 8 to 9 s.
	var turns := _run(_turning(104.0), 8.5).spin / TAU
	expect_true(turns > 67.0 and turns < 77.0, "%f" % turns)
	expect_eq(_run(_turning(104.0), 60.0).spin, 0.0)


func test_a_circle_of_the_wrist_is_thirty_turns_of_the_wheel() -> void:
	_spec.assist = 1.0
	var state := _run(_turning(40.0), 12.0, 2.0, 1.0)
	expect_true(absf(state.spin / TAU - 60.0) < 1.0, "%f" % (state.spin / TAU))
	expect_true(absf(state.ring_speed - 2.0 * TAU) < 0.1)


func test_either_way_round_speeds_it_up_and_slow_circles_do_not() -> void:
	expect_true(_run(_turning(40.0), 2.0, -3.0, 1.0).spin > 55.0 * TAU)
	expect_true(_run(_turning(80.0), 2.0, 1.0, 1.0).spin < 80.0 * TAU)


func test_a_finger_stops_it() -> void:
	expect_eq(_run(_turning(100.0), 1.2, 3.0, 1.0, true).spin, 0.0)


func test_more_lamps_burn_the_faster_it_turns() -> void:
	expect_eq(_spec.lamps_at(0.0), 0.0)
	expect_eq(_spec.lamps_at(_spec.first_lamp), 1.0)
	expect_eq(_spec.lamps_at(_spec.fastest), float(GyroballSpec.LAMPS))


func test_bad_input_does_no_harm() -> void:
	var state := GyroballPhysics.step(_turning(50.0), NAN, INF, false, _spec, FRAME)
	expect_true(is_finite(state.spin))
	state = GyroballPhysics.with_push(state, NAN, _spec)
	expect_true(is_finite(state.spin))
	expect_eq(GyroballSpec.from_dict({"wheel": {"ratio": "x"}, "materials": 3}, "none").ratio, 30.0)
