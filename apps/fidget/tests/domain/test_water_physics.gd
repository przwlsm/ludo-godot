extends TestSuite
## The water and its candles against measured and worked out numbers.

const FRAME := 1.0 / 90.0

var _spec := WaterSpec.new()


func _run(state: WaterState, seconds: float, fingers := {}, level := Vector2.ZERO) -> WaterState:
	for i in roundi(seconds / FRAME):
		state = WaterPhysics.step(state, fingers, level, Vector2.ZERO, _spec, FRAME)
	return state


func _alone(at: Array) -> WaterState:
	var state := WaterState.new()
	for place: Vector2 in at:
		var candle := WaterState.Candle.new()
		candle.at = place
		state.candles.append(candle)
	return state


func test_no_ripple_is_slower_than_23_cm_a_second() -> void:
	var slowest := INF
	for i in range(2, 200):
		slowest = minf(slowest, WaterSpec.crest_speed(i * 0.001))
	expect_true(absf(slowest - 0.231) < 0.002, "%f" % slowest)


func test_the_ring_picture_is_where_the_sums_put_it() -> void:
	var image: Image = preload("res://assets/water/ripple.png").get_image()
	for pair: Array in [[0.1, 26.0], [0.2, 50.0], [0.3, 74.0]]:
		var row := roundi(pair[0] / 1.6 * (image.get_height() - 1))
		var best := 0
		for x in image.get_width():
			if image.get_pixel(x, row).r > image.get_pixel(best, row).r:
				best = x
		var far := (best + 0.5) / image.get_width() * 160.0
		expect_true(absf(far - pair[1]) < 5.0, "%s: %f mm" % [pair, far])


func test_a_candle_bobs_as_fast_as_it_should_and_settles() -> void:
	var state := _alone([Vector2.ZERO])
	state.candles[0].high = 0.004
	var crossings := []
	var before := 0.004
	for i in 120:
		state = _run(state, FRAME)
		if signf(state.candles[0].high) != signf(before) and absf(before) > 1e-6:
			crossings.append(i * FRAME)
		before = state.candles[0].high
	expect_true(crossings.size() >= 3)
	var hertz: float = 0.5 / (crossings[2] - crossings[1])
	expect_true(absf(hertz - 3.4) < 0.4, "%f Hz" % hertz)
	expect_true(absf(before) < 0.0004)


func test_near_candles_find_each_other_and_far_ones_do_not() -> void:
	var gap := func(state: WaterState) -> float: return state.candles[0].at.distance_to(state.candles[1].at) - _spec.wide * 2.0
	var near := _alone([Vector2(-_spec.wide - 0.004, 0.0), Vector2(_spec.wide + 0.004, 0.0)])
	near = _run(near, 12.0)
	expect_true(gap.call(near) < 0.001, "8 mm apart they touch: %f" % gap.call(near))
	var far := _alone([Vector2(0.0, -_spec.wide - 0.018), Vector2(0.0, _spec.wide + 0.018)])
	far = _run(far, 12.0)
	expect_true(gap.call(far) > 0.034)


func test_the_water_swings_and_calms_after_a_tilt() -> void:
	var state := _run(WaterState.calm(_spec), 0.5, {}, Vector2(0.12, 0.0))
	var laps := 0
	var most := 0.0
	for i in 900:
		state = WaterPhysics.step(state, {}, Vector2.ZERO, Vector2.ZERO, _spec, FRAME)
		most = maxf(most, state.slosh.length()) if i < 60 else most
		laps += state.events.filter(func(e: Array) -> bool: return e[0] == WaterState.Event.LAP).size()
	expect_true(most > 0.05)
	expect_true(laps >= 3, "%d laps" % laps)
	expect_true(state.slosh.length() < 0.004)


func test_candles_never_leave_the_dish_or_lie_over_each_other() -> void:
	var state := WaterState.calm(_spec)
	for i in 900:
		var finger := Vector2(sin(i * 0.05) * 0.055, cos(i * 0.031) * 0.095)
		state = WaterPhysics.step(state, {0: finger}, Vector2(sin(i * 0.02), 0.0) * 0.2, Vector2.ZERO, _spec, FRAME)
	for i in state.candles.size():
		expect_true(_spec.room(state.candles[i].at) > _spec.wide - 0.003)
		for j in i:
			expect_true(state.candles[i].at.distance_to(state.candles[j].at) > _spec.wide * 2.0 - 0.005)
	expect_true(state.rings.size() <= WaterSpec.MOST_RINGS)


func test_a_held_candle_goes_with_the_finger() -> void:
	var state := _alone([Vector2.ZERO])
	for i in 60:
		state = WaterPhysics.step(state, {0: Vector2(0.0, 0.0005 * i)}, Vector2.ZERO, Vector2.ZERO, _spec, FRAME)
	expect_true(state.candles[0].at.y > 0.02)
	expect_true(state.candles[0].high < -0.001, "it sinks a little")


func test_everything_calms_and_bad_input_does_no_harm() -> void:
	var state := WaterPhysics.step(WaterState.calm(_spec), {0: Vector2(NAN, 0.0)}, Vector2.ZERO, Vector2.ZERO, _spec, FRAME)
	state = WaterPhysics.step(state, {}, Vector2(INF, 0.0), Vector2.ZERO, _spec, FRAME)
	state = _run(WaterPhysics.with_ring(state, Vector2.ZERO, 1.0), 45.0)
	expect_true(state.is_calm())
	var spec := WaterSpec.from_dict({"candles": {"count": 99, "wide": "x"}, "slosh": 3}, "none")
	expect_eq(spec.count, WaterSpec.MOST_CANDLES)
