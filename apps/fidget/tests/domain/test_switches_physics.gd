extends TestSuite
## The switches against measured and worked out times.

const FRAME := 1.0 / 90.0

var _spec := SwitchesSpec.new()


## Runs until it lies still; gives [state, events with their time since the start].
func _finish(state: SwitchesState, frame := FRAME) -> Array:
	var all := []
	var time := 0.0
	for i in roundi(0.6 / frame):
		state = SwitchesPhysics.step(state, {}, [], _spec, frame)
		for event: Array in state.events:
			all.append([event[0], event[1], event[2], time + event[3]])
		time += frame
	return [state, all]


func test_past_the_middle_it_finishes_in_the_real_time() -> void:
	for pair: Array in [[SwitchesSpec.Part.TOGGLE, 0.005, 0.010], [SwitchesSpec.Part.ROCKER, 0.001, 0.003], [SwitchesSpec.Part.ROTARY, 0.010, 0.020]]:
		var events: Array = _finish(SwitchesPhysics.tapped(SwitchesState.new(), pair[0]))[1]
		expect_eq(events[0][1], SwitchesState.Event.GOES)
		expect_eq(events[1][1], SwitchesState.Event.LANDS)
		var took: float = events[1][3] - events[0][3]
		expect_true(took > pair[1] and took < pair[2], "%s: %f s" % [SwitchesSpec.NAMES[pair[0]], took])


func test_a_flip_is_the_same_at_every_frame_rate() -> void:
	var first := []
	for rate: float in [30.0, 60.0, 90.0, 120.0]:
		var events: Array = _finish(SwitchesPhysics.tapped(SwitchesState.new(), SwitchesSpec.Part.TOGGLE), 1.0 / rate)[1]
		if first.is_empty():
			first = events
		expect_eq(events.size(), first.size())
		for i in events.size():
			expect_true(absf(events[i][3] - first[i][3]) < 0.0005, "%f: %s %s" % [rate, events[i], first[i]])


func test_let_go_before_the_middle_and_it_falls_back() -> void:
	var state := SwitchesPhysics.step(SwitchesState.new(), {SwitchesSpec.Part.TOGGLE: -0.08}, [], _spec, FRAME)
	expect_true(absf(state.snaps[0].at + 0.08) < 0.001, "it follows the finger")
	state = _finish(state)[0]
	expect_false(state.is_on(SwitchesSpec.Part.TOGGLE))
	expect_true(state.is_still())
	state = SwitchesPhysics.step(SwitchesState.new(), {SwitchesSpec.Part.TOGGLE: 0.08}, [], _spec, FRAME)
	expect_true(_finish(state)[0].is_on(SwitchesSpec.Part.TOGGLE), "past it, it goes over")


func test_the_button_changes_once_a_press_however_long() -> void:
	var state := SwitchesState.new()
	var catches := 0
	for i in 200:
		state = SwitchesPhysics.step(state, {}, [SwitchesSpec.Part.BUTTON], _spec, FRAME)
		catches += state.events.filter(func(e: Array) -> bool: return e[1] == SwitchesState.Event.CATCHES).size()
	expect_eq(catches, 1)
	expect_eq(state.button.deep, SwitchesSpec.BUTTON_DEEP)
	state = _finish(state)[0]
	expect_true(state.is_on(SwitchesSpec.Part.BUTTON))
	expect_eq(state.button.deep, SwitchesSpec.BUTTON_RESTS)
	state = _finish(SwitchesPhysics.step(state, {}, [SwitchesSpec.Part.BUTTON], _spec, FRAME))[0]
	expect_false(state.is_on(SwitchesSpec.Part.BUTTON))
	expect_eq(state.button.deep, 0.0)


func test_a_quick_tap_still_presses_the_key_all_the_way() -> void:
	var state := SwitchesPhysics.step(SwitchesState.new(), {}, [SwitchesSpec.Part.KEY], _spec, FRAME)
	var done := _finish(state)
	var kinds: Array = done[1].map(func(e: Array) -> int: return e[1])
	expect_eq(kinds, [SwitchesState.Event.CLICKS, SwitchesState.Event.BOTTOM, SwitchesState.Event.OUT])
	var gap: float = done[1][1][3] - done[1][0][3]
	expect_true(gap > 0.010 and gap < 0.020, "click to knock %f s" % gap)
	expect_true(done[0].is_still())


func test_shutting_the_cover_switches_off() -> void:
	var state: SwitchesState = _finish(SwitchesPhysics.tapped(SwitchesState.new(), SwitchesSpec.Part.COVER))[0]
	state = _finish(SwitchesPhysics.tapped(state, SwitchesSpec.Part.LEVER))[0]
	expect_true(state.is_on(SwitchesSpec.Part.COVER) and state.is_on(SwitchesSpec.Part.LEVER))
	state = _finish(SwitchesPhysics.tapped(state, SwitchesSpec.Part.COVER))[0]
	expect_false(state.is_on(SwitchesSpec.Part.COVER))
	expect_false(state.is_on(SwitchesSpec.Part.LEVER))


func test_the_rotary_goes_round_and_round() -> void:
	var state := SwitchesState.new()
	for i in 5:
		state = _finish(SwitchesPhysics.tapped(state, SwitchesSpec.Part.ROTARY))[0]
	expect_eq(state.snaps[SwitchesSpec.Part.ROTARY].turns, 5)
	expect_eq(state.snaps[SwitchesSpec.Part.ROTARY].at, -1.0)


func test_bad_data_does_no_harm() -> void:
	var spec := SwitchesSpec.from_dict({"toggle": {"rate": 1e9, "push": "x"}, "all": 4, "key": {"down": -1}}, "none")
	expect_eq(spec.rate[0], 3000.0)
	var state := SwitchesPhysics.step(SwitchesState.new(), {0: INF}, [99], spec, NAN)
	expect_true(is_finite(state.snaps[0].at))
