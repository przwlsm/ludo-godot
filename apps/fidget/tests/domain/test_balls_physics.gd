extends TestSuite
## The balls against the physics of real ones (docs/balls-plan.md).


func _spec(material := "steel") -> BallsSpec:
	return BallsSpec.from_dict(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/balls.json")), material)


## Only ball 0 matters; the others wait far off in the corners' row.
func _alone(spec: BallsSpec, at: Vector2) -> BallsState:
	var state := BallsState.scattered(spec)
	for i in range(1, BallsSpec.COUNT):
		state.place[i] = Vector2(-spec.room().x + (i - 1) % 5 * spec.radius * 2.05, -spec.room().y + (i - 1) / 5 * spec.radius * 2.05)
	state.place[0] = at
	return state


func _run(state: BallsState, pull: Vector2, spec: BallsSpec, seconds: float, frame := 1.0 / 90.0) -> BallsState:
	for i in roundi(seconds / frame):
		state = BallsPhysics.step(state, pull, {}, [], spec, frame)
	return state


func test_it_rolls_at_five_sevenths_of_the_slope() -> void:
	var spec := _spec()
	spec.resistance = 0.0
	spec.drag = 0.0
	# 10 degrees for 0.2 s: 9.81 * sin(10) * 5/7 = 1.217 m/s2.
	var state := _run(_alone(spec, Vector2(0.0, 0.03)), Vector2(0.0, -9.81 * sin(deg_to_rad(10.0))), spec, 0.2)
	expect_true(absf(state.speed[0].y + 0.2434) < 0.003, "%.4f m/s" % state.speed[0].y)
	expect_true(absf(state.place[0].y - (0.03 - 0.02434)) < 0.0005, "%.4f m" % state.place[0].y)


func test_a_slight_slope_holds_still_and_a_bit_more_does_not() -> void:
	var spec := _spec()
	var level := _run(_alone(spec, Vector2.ZERO), Vector2(0.03, 0.0), spec, 0.5)
	expect_eq(level.place[0], Vector2.ZERO)
	var tipped := _run(_alone(spec, Vector2.ZERO), Vector2(0.2, 0.0), spec, 0.5)
	expect_true(tipped.place[0].x > 0.005)


func test_a_straight_knock_passes_the_speed_on() -> void:
	var spec := _spec()
	var state := _alone(spec, Vector2(-0.015, 0.02))
	state.place[1] = Vector2(0.0, 0.02)
	state.speed[0] = Vector2(0.3, 0.0)
	state = _run(state, Vector2.ZERO, spec, 0.06)
	expect_true(state.speed[1].x > 0.25 and absf(state.speed[0].x) < 0.03, "%s then %s" % [state.speed[0], state.speed[1]])


func test_knocks_never_add_energy() -> void:
	var spec := _spec()
	spec.resistance = 0.0
	spec.drag = 0.0
	var state := BallsState.scattered(spec)
	for i in BallsSpec.COUNT:
		state.speed[i] = Vector2.from_angle(i * 2.4) * 0.8
	var before := 1e9
	for i in 300:
		var energy := 0.0
		for one in state.speed:
			energy += one.length_squared()
		expect_true(energy <= before * 1.0001, "frame %d: %.4f after %.4f" % [i, energy, before])
		before = energy
		state = BallsPhysics.step(state, Vector2.ZERO, {}, [], spec, 1.0 / 90.0)


func test_a_crowd_in_a_corner_lies_still_and_apart() -> void:
	for material: String in BallsSpec.MATERIALS:
		var spec := _spec(material)
		var state := _run(BallsState.scattered(spec), Vector2(4.0, -7.0), spec, 4.0)
		var least := 1.0
		for i in BallsSpec.COUNT:
			expect_true(absf(state.place[i].x) <= spec.room().x + 1e-6 and absf(state.place[i].y) <= spec.room().y + 1e-6)
			for j in i:
				least = minf(least, state.place[i].distance_to(state.place[j]))
		expect_true(least > spec.radius * 1.97, "%s: %.2f mm apart" % [material, least * 1000.0])
		expect_true(state.fastest() < 0.05, "%s: %.3f m/s" % [material, state.fastest()])


func test_it_turns_as_far_as_it_rolls() -> void:
	var spec := _spec()
	spec.resistance = 0.0
	spec.drag = 0.0
	var state := _alone(spec, Vector2(-0.01, 0.02))
	state.turn[0] = Quaternion.IDENTITY
	state.speed[0] = Vector2(0.1, 0.0)
	state = _run(state, Vector2.ZERO, spec, 0.1)
	var gone := state.place[0].x + 0.01
	expect_true(absf(state.turn[0].get_angle() - gone / spec.radius) < 0.02, "%.3f and %.3f" % [state.turn[0].get_angle(), gone / spec.radius])
