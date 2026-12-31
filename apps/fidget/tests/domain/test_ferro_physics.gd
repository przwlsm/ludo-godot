extends TestSuite
## The magnetic liquid behaves as real ferrofluid does (docs/ferro-plan.md).


func _spec(material := "black") -> FerroSpec:
	return FerroSpec.from_dict(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/ferro.json")), material)


func _run(state: FerroState, magnets: Array, spec: FerroSpec, seconds: float, slope := Vector2.ZERO, frame := 1.0 / 90.0) -> FerroState:
	for i in roundi(seconds / frame):
		state = FerroPhysics.step(state, magnets, slope, spec, frame)
	return state


func _standing(state: FerroState) -> int:
	return Array(state.tall).filter(func(tall: float) -> bool: return tall > 0.4).size()


func test_without_a_magnet_it_is_one_smooth_puddle() -> void:
	var spec := _spec()
	var state := _run(FerroState.puddle(spec), [], spec, 2.0)
	expect_eq(_standing(state), 0)
	expect_true(state.fastest() < 0.002, "still moving at %.4f" % state.fastest())
	for i in FerroSpec.COUNT:
		expect_true(state.place[i].length() < 0.024, "a lump at %.1f mm" % (state.place[i].length() * 1000.0))


func test_spikes_stand_up_only_in_a_strong_field() -> void:
	var spec := _spec()
	expect_eq(spec.spike(spec.spikes_from * 0.95), 0.0)
	expect_true(spec.spike(spec.spikes_full) > 0.7, "soon after the limit they are tall")
	expect_eq(_standing(_run(FerroState.puddle(spec), [[Vector2.ZERO, 0.3]], spec, 0.6)), 0, "a magnet far below")
	for material: String in FerroSpec.MATERIALS:
		var many := _standing(_run(FerroState.puddle(_spec(material)), [[Vector2.ZERO, 1.0]], _spec(material), 0.8))
		expect_true(many >= 12 and many <= 30, "%s: %d spikes, 17 in the photo" % [material, many])


func test_spikes_keep_their_distance() -> void:
	var spec := _spec()
	var state := _run(FerroState.puddle(spec), [[Vector2.ZERO, 1.0]], spec, 1.0)
	for i in FerroSpec.COUNT:
		var nearest := INF
		for j in FerroSpec.COUNT:
			if i != j:
				nearest = minf(nearest, state.place[i].distance_to(state.place[j]))
		expect_true(nearest > 0.0035 and nearest < 0.010, "%.1f mm; at most 10 in a real one" % (nearest * 1000.0))


func test_outer_spikes_lean_outwards() -> void:
	var spec := _spec()
	var state := _run(FerroState.puddle(spec), [[Vector2.ZERO, 1.0]], spec, 1.0)
	for i in FerroSpec.COUNT:
		if state.tall[i] > 0.4 and state.place[i].length() > 0.006:
			expect_true(state.lean[i].dot(state.place[i]) > 0.0)


func test_it_follows_the_magnet_and_melts_back() -> void:
	var spec := _spec()
	var at := Vector2(0.012, 0.025)
	var state := _run(FerroState.puddle(spec), [[at, 1.0]], spec, 1.5)
	expect_true(state.middle().distance_to(at) < 0.006, "%.1f mm away" % (state.middle().distance_to(at) * 1000.0))
	state = _run(state, [], spec, 0.6)
	expect_eq(_standing(state), 0)


func test_it_never_leaves_the_dish() -> void:
	var spec := _spec()
	var state := FerroState.puddle(spec)
	for corner: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1)]:
		state = _run(state, [[spec.half * corner, 1.0]], spec, 0.7, corner * 9.8)
		for one in state.place:
			expect_true(absf(one.x) < spec.half.x and absf(one.y) < spec.half.y and one.is_finite())


func test_the_frame_rate_does_not_change_it() -> void:
	var spec := _spec()
	var slow := _run(FerroState.puddle(spec), [[Vector2(0.01, 0.0), 1.0]], spec, 1.0, Vector2.ZERO, 1.0 / 30.0)
	var fast := _run(FerroState.puddle(spec), [[Vector2(0.01, 0.0), 1.0]], spec, 1.0, Vector2.ZERO, 1.0 / 120.0)
	expect_true(slow.middle().distance_to(fast.middle()) < 0.002)
	expect_true(absi(_standing(slow) - _standing(fast)) <= 4, "%d and %d" % [_standing(slow), _standing(fast)])
