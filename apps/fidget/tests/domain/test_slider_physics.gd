extends TestSuite
## The slider against the physics of real magnets (docs/slider-plan.md).


func _spec(material := "titanium") -> SliderSpec:
	return SliderSpec.from_dict(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/slider.json")), material)


func _at(place: Vector2) -> SliderState:
	var state := SliderState.new()
	state.place = place
	return state


func _run(state: SliderState, spec: SliderSpec, seconds: float, grips: Array[SliderGrip] = [], frame := 1.0 / 90.0) -> Array:
	var passed := []
	for i in roundi(seconds / frame):
		state = SliderPhysics.step(state, grips, spec, frame)
		passed.append_array(state.passed)
	return [state, passed]


## A thumb takes the plate's middle along at a steady speed. Returns
## [state, events, how far the thumb had gone when the magnets let go].
func _drag(state: SliderState, spec: SliderSpec, by: Vector2, seconds: float) -> Array:
	var grip := SliderGrip.new()
	grip.at = state.place
	grip.way = by.normalized()
	var from := state.place
	var passed := []
	var let_go_at := -1.0
	var frames := roundi(seconds * 200.0)
	for i in frames:
		grip.was_at = grip.at
		grip.at = from + by * (i + 1.0) / frames
		state = SliderPhysics.step(state, [grip] as Array[SliderGrip], spec, 1.0 / 200.0)
		for event: Array in state.passed:
			passed.append(event)
			if event[0] == SliderState.Event.RIDGE and let_go_at < 0.0:
				let_go_at = (grip.at - from).length()
	return [state, passed, let_go_at]


func _count(passed: Array, what: SliderState.Event) -> int:
	return passed.filter(func(event: Array) -> bool: return event[0] == what).size()


func test_it_weighs_what_a_real_one_does() -> void:
	var grams := _spec().mass() * 2000.0
	expect_true(grams > 45.0 and grams < 65.0, "%.0f g for both plates, real titanium ones 51-55 g" % grams)


func test_the_magnets_hold_like_real_ones() -> void:
	var spec := _spec()
	var most := 0.0
	for i in 100:
		most = maxf(most, -SliderPhysics.pull(spec.seat(1) + Vector2(0.0, spec.pitch * 0.5 * i / 100.0), 0.0, spec).y)
	expect_true(most > 10.0 and most < 14.0, "six magnets, %.1f N to get away" % most)
	expect_true(SliderPhysics.pull(spec.seat(1), 0.0, spec).w > 24.0)


func test_every_resting_place_rests() -> void:
	for material: String in SliderSpec.MATERIALS:
		var spec := _spec(material)
		for along in 4:
			for aside: int in [-1, 0, 1]:
				var after: SliderState = _run(_at(spec.seat(along, aside) + Vector2(0.001, -0.001)), spec, 0.6)[0]
				expect_true(after.place.distance_to(spec.seat(along, aside)) < 0.0006, "%s %d %d: %s" % [material, along, aside, after.place])
				expect_true(SliderPhysics.is_calm(after, spec), "%s %d %d is still" % [material, along, aside])


func test_a_small_push_comes_back() -> void:
	var spec := _spec()
	var pushed: SliderState = _drag(_at(spec.seat(1)), spec, Vector2(0.0, 0.004), 0.3)[0]
	expect_true(pushed.place.y > spec.seat(1).y + 0.0005, "it gives a little")
	var after: SliderState = _run(pushed, spec, 0.5)[0]
	expect_true(after.place.distance_to(spec.seat(1)) < 0.0006, "%s" % after.place)


func test_it_resists_then_jumps_ahead_to_the_next_place() -> void:
	for material: String in SliderSpec.MATERIALS:
		var spec := _spec(material)
		var result := _drag(_at(spec.seat(1)), spec, Vector2(0.0, spec.pitch), 0.25)
		expect_eq(_count(result[1], SliderState.Event.RIDGE), 1, material)
		expect_true(_count(result[1], SliderState.Event.SEAT) >= 1, "%s arrives" % material)
		expect_true(result[2] > 0.005 and result[2] < 0.0099, "%s let go with the thumb at %.1f mm" % [material, result[2] * 1000.0])
		var fastest := 0.0
		for event: Array in result[1]:
			fastest = maxf(fastest, event[1])
		expect_true(fastest > 0.3, "%s snaps at %.2f m/s, the thumb moves at 0.04" % [material, fastest])


func test_it_goes_sideways_too() -> void:
	var spec := _spec()
	var after: SliderState = _run(_drag(_at(spec.seat(1)), spec, Vector2(spec.across, 0.0), 0.3)[0], spec, 0.4)[0]
	expect_true(after.place.distance_to(spec.seat(1, 1)) < 0.0008, "%s" % after.place)


func test_pushing_a_corner_twists_it_and_the_magnets_straighten_it() -> void:
	var spec := _spec()
	var grip := SliderGrip.new()
	grip.on_plate = Vector2(0.012, 0.018)
	grip.was_at = spec.seat(1) + grip.on_plate
	grip.at = grip.was_at + Vector2(0.0, 0.004)
	var state := SliderPhysics.step(_at(spec.seat(1)), [grip] as Array[SliderGrip], spec, 0.02)
	grip.was_at = grip.at
	state = SliderPhysics.step(state, [grip] as Array[SliderGrip], spec, 0.02)
	expect_true(state.angle > 0.01, "%.3f" % state.angle)
	var after: SliderState = _run(state, spec, 0.6)[0]
	expect_true(absf(after.angle) < 0.03, "%.3f" % after.angle)


func test_it_never_gains_energy_and_settles_quickly() -> void:
	var spec := _spec()
	var state := _at(spec.seat(1) + Vector2(0.0, 0.0045))
	var most := 0.0
	var time := 0.0
	while not SliderPhysics.is_calm(state, spec) and time < 2.0:
		state = SliderPhysics.step(state, [] as Array[SliderGrip], spec, 0.002)
		time += 0.002
		most = maxf(most, absf(state.place.y - spec.seat(1).y))
	expect_true(most < 0.0045, "%.4f" % most)
	expect_true(time > 0.01 and time < 0.25, "still after %.3f s" % time)


func test_the_frame_rate_does_not_change_it() -> void:
	var spec := _spec()
	var ends := []
	for frame: float in [1.0 / 30.0, 1.0 / 60.0, 1.0 / 120.0]:
		var passed: Array = _run(_at(spec.seat(1) + Vector2(0.0, 0.0045)), spec, 0.2, [], frame)[1]
		ends.append(passed[0][1])
	expect_true(absf(ends[0] - ends[2]) < 0.05 * ends[2], "%s" % [ends])


func test_it_never_jams_twisted() -> void:
	for material: String in SliderSpec.MATERIALS:
		var spec := _spec(material)
		for along in 4:
			for twist: float in [-0.35, 0.2, 0.35]:
				var state := _at(spec.seat(along))
				state.angle = twist
				var after: SliderState = _run(state, spec, 0.6)[0]
				expect_true(absf(after.angle) < 0.045, "%s place %d from %.2f: %.3f" % [material, along, twist, after.angle])
