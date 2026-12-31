extends TestSuite
## The click pen's spring and cam (docs/pen-plan.md).


func _spec(material: String) -> PenSpec:
	return PenSpec.from_dict(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/pen.json")), material)


## Holds the button, lets go, waits. Returns [state, events with their time].
func _click(state: PenState, spec: PenSpec, hold: float, frame := 0.001) -> Array:
	var seen := []
	var time := 0.0
	while time < hold + 0.25:
		state = PenPhysics.step(state, time < hold, spec, frame)
		time += frame
		for event: Array in state.events:
			seen.append([event[0], event[1], time])
	return [state, seen]


func _count(seen: Array, what: PenState.Event) -> int:
	return seen.filter(func(event: Array) -> bool: return event[0] == what).size()


func test_the_push_is_that_of_a_real_pen() -> void:
	for material: String in PenSpec.MATERIALS:
		var spec := _spec(material)
		expect_true(spec.push_back(0.0) > 0.5 and spec.push_back(spec.bottom) < 4.0, "%s: %.1f to %.1f N" % [material, spec.push_back(0.0), spec.push_back(spec.bottom)])


func test_one_click_out_the_next_one_in() -> void:
	for material: String in PenSpec.MATERIALS:
		var spec := _spec(material)
		var out := _click(PenState.new(), spec, 0.15)
		expect_true(out[0].writing and is_equal_approx(out[0].down, spec.latched), "%s stays out at %.4f" % [material, out[0].down])
		expect_eq(_count(out[1], PenState.Event.TOOTH), 1, material)
		expect_true(PenPhysics.is_calm(out[0], spec), material)
		var back := _click(out[0], spec, 0.15)
		expect_true(not back[0].writing and back[0].down == 0.0, "%s goes in again" % material)


func test_half_a_press_changes_nothing() -> void:
	var spec := _spec("clear")
	var result := _click(PenState.new(), spec, 0.018)
	expect_false(result[0].writing)
	expect_eq(result[0].down, 0.0)
	expect_eq(_count(result[1], PenState.Event.TOOTH), 0)


func test_the_spring_throws_it_back_quickly() -> void:
	var spec := _spec("clear")
	var seen: Array = _click(PenState.new(), spec, 0.15)[1]
	for event: Array in seen:
		if event[0] == PenState.Event.REST:
			expect_true(event[1] > 0.3 and event[1] < 3.0, "%.2f m/s" % event[1])
			expect_true(event[2] - 0.15 < 0.03, "%.0f ms after the finger" % ((event[2] - 0.15) * 1000.0))
			return
	expect_true(false, "it never came back")


func test_the_frame_rate_does_not_change_it() -> void:
	var spec := _spec("clear")
	var speeds := []
	for frame: float in [1.0 / 30.0, 1.0 / 120.0]:
		var hardest := 0.0
		for event: Array in _click(PenState.new(), spec, 0.2, frame)[1]:
			hardest = maxf(hardest, event[1])
		speeds.append(hardest)
	expect_true(absf(speeds[0] - speeds[1]) < 0.1 * speeds[1], "%s" % [speeds])
