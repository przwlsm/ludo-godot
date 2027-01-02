extends TestSuite
## The spinner against real ones. Sources: docs/toys.md.

const DATA := "res://data/toys/spinner.json"


func _spec(material: String) -> SpinnerSpec:
	return SpinnerSpec.from_dict(JSON.parse_string(FileAccess.get_file_as_string(DATA)), material)


func _spinning(speed: float) -> SpinnerState:
	var state := SpinnerState.new()
	state.spin = speed
	return state


func _near(actual: float, wanted: float, share: float, what: String) -> void:
	expect_true(absf(actual - wanted) <= absf(wanted) * share, "%s: %.3f, wanted %.3f" % [what, actual, wanted])


func test_plastic_ends_like_the_filmed_one() -> void:
	# Filmed: 2.1 rad/s lost every second over the last 7 s, then a dead stop.
	var spec := _spec("plastic")
	_near(SpinnerPhysics.rest_time(14.7, spec), 7.0, 0.1, "last seconds")
	var state := _spinning(2.1)
	for i in 120:
		state = SpinnerPhysics.step(state, SpinnerInput.new(), spec, 1.0 / 60.0)
	expect_eq(state.spin, 0.0, "stopped dead, not fading")


func test_steel_spins_as_long_as_the_measured_one() -> void:
	_near(SpinnerPhysics.rest_time(140.0, _spec("steel")), 104.0, 0.1, "140 rad/s to rest")


func test_materials_feel_different() -> void:
	expect_true(SpinnerPhysics.rest_time(100.0, _spec("ceramic")) > SpinnerPhysics.rest_time(100.0, _spec("plastic")) * 1.5, "ceramic outlasts plastic")
	expect_true(_spec("brass").inertia > _spec("steel").inertia, "brass is heavier")


func test_same_at_any_frame_rate() -> void:
	var ends := []
	for rate: int in [30, 60, 90, 120]:
		var state := _spinning(80.0)
		for i in rate * 5:
			state = SpinnerPhysics.step(state, SpinnerInput.new(), _spec("steel"), 1.0 / rate)
		ends.append(state)
	for end: SpinnerState in ends:
		_near(end.spin, ends[0].spin, 0.001, "spin")
		expect_true(absf(angle_difference(end.angle, ends[0].angle)) < 0.05, "angle %.3f and %.3f" % [end.angle, ends[0].angle])


func test_turning_the_phone_leaves_the_spin_alone() -> void:
	var spec := _spec("steel")
	var quiet := _spinning(60.0)
	var turned := _spinning(60.0)
	var twist := SpinnerInput.new()
	twist.turn = Vector3(0, 0, (PI / 2.0) / 30.0)  # a quarter turn in half a second
	for i in 30:
		quiet = SpinnerPhysics.step(quiet, SpinnerInput.new(), spec, 1.0 / 60.0)
		turned = SpinnerPhysics.step(turned, twist, spec, 1.0 / 60.0)
	_near(turned.spin, quiet.spin, 0.001, "spin in the room")
	expect_true(absf(angle_difference(turned.angle, quiet.angle - PI / 2.0)) < 0.01, "on screen it turns back by the same quarter")


func test_a_resting_spinner_follows_a_slow_turn_and_slips_in_a_fast_one() -> void:
	var spec := _spec("steel")
	var turned := {}
	for speed: float in [0.05, 6.0]:
		var state := SpinnerState.new()
		var twist := SpinnerInput.new()
		twist.turn = Vector3(0, 0, speed / 60.0)
		for i in 30:
			state = SpinnerPhysics.step(state, twist, spec, 1.0 / 60.0)
		turned[speed] = absf(angle_difference(state.angle, 0.0))
	expect_true(turned[0.05] < 0.01, "carried along")
	expect_true(turned[6.0] > 1.0, "left behind")


func test_a_finger_never_gives_more_than_its_own_speed() -> void:
	var spec := _spec("plastic")
	var flick := SpinnerInput.new()
	flick.finger = SpinnerInput.Finger.ARMS
	flick.finger_spin = 40.0
	var state := SpinnerState.new()
	for i in 120:
		state = SpinnerPhysics.step(state, flick, spec, 1.0 / 60.0)
	expect_true(state.spin <= 40.0 * spec.assist + 0.001, "got %.1f" % state.spin)
	flick.finger_spin = 1e9
	for i in 120:
		state = SpinnerPhysics.step(state, flick, spec, 1.0 / 60.0)
	expect_true(state.spin <= spec.top_speed + 0.001, "never past the top speed")


func test_heavy_takes_a_flick_and_a_second_adds() -> void:
	var spec := _spec("steel")
	var flick := SpinnerInput.new()
	flick.finger = SpinnerInput.Finger.ARMS
	flick.finger_spin = 60.0
	var state := SpinnerState.new()
	for i in 3:
		state = SpinnerPhysics.step(state, flick, spec, 1.0 / 90.0)
	var first := state.spin
	expect_true(first > 20.0, "a 33 ms flick spins it: %.1f" % first)
	flick.finger_spin = 25.0
	for i in 5:
		state = SpinnerPhysics.step(state, flick, spec, 1.0 / 90.0)
	expect_true(state.spin > first * 0.95, "a slower flick the same way hardly slows it")


func test_holding_stops_it_and_the_cap_is_gentler() -> void:
	var spec := _spec("steel")
	var times := {}
	for part: int in [SpinnerInput.Finger.ARMS, SpinnerInput.Finger.CAP]:
		var hold := SpinnerInput.new()
		hold.finger = part
		var state := _spinning(60.0)
		var frames := 0
		while state.spin != 0.0 and frames < 6000:
			state = SpinnerPhysics.step(state, hold, spec, 1.0 / 60.0)
			frames += 1
		times[part] = frames / 60.0
	expect_true(times[SpinnerInput.Finger.ARMS] < 0.5, "grabbed: %.2f s" % times[SpinnerInput.Finger.ARMS])
	expect_true(times[SpinnerInput.Finger.CAP] > 2.0 and times[SpinnerInput.Finger.CAP] < 8.0, "pinched: %.2f s" % times[SpinnerInput.Finger.CAP])


func test_wobble_answers_a_tilt_and_settles() -> void:
	var spec := _spec("steel")
	var tilt := SpinnerInput.new()
	tilt.turn = Vector3(3.0 / 60.0, 0, 0)
	var spinning := _spinning(100.0)
	var still := SpinnerState.new()
	for i in 10:
		spinning = SpinnerPhysics.step(spinning, tilt, spec, 1.0 / 60.0)
		still = SpinnerPhysics.step(still, tilt, spec, 1.0 / 60.0)
	expect_true(spinning.wobble.length() > 0.01, "spinning: %.4f" % spinning.wobble.length())
	expect_true(still.wobble.length() < 0.001, "a still one doesn't")
	expect_true(spinning.wobble.length() <= spec.wobble_most + 1e-6)
	for i in 90:
		spinning = SpinnerPhysics.step(spinning, SpinnerInput.new(), spec, 1.0 / 60.0)
	expect_true(spinning.wobble.length() < 0.002, "settled")


func test_bad_data_and_long_pauses_are_safe() -> void:
	var spec := SpinnerSpec.from_dict({"shape": 5, "touch": {"push": "x", "topSpeed": INF}, "materials": {"steel": {"density": -1}}}, "chalk")
	expect_eq(spec.material, "steel")
	expect_true(spec.inertia > 0.0 and is_finite(spec.top_speed))
	var state := SpinnerPhysics.step(_spinning(50.0), SpinnerInput.new(), _spec("steel"), 600.0)
	expect_true(state.spin > 40.0, "ten minutes in the background is not played back")


func test_where_a_finger_lands() -> void:
	var spec := _spec("steel")
	expect_eq(SpinnerInput.part_at(Vector2(0.005, 0), spec), SpinnerInput.Finger.CAP)
	expect_eq(SpinnerInput.part_at(Vector2(0, 0.03), spec), SpinnerInput.Finger.ARMS)
	expect_eq(SpinnerInput.part_at(Vector2(0.09, 0), spec), SpinnerInput.Finger.NONE)
	_near(SpinnerInput.spin_of(Vector2(0.02, 0), Vector2(0, 1.0)), 50.0, 0.001, "up on the right is anticlockwise")
