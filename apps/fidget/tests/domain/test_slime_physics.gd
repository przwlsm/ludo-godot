extends TestSuite
## Slime: springy for a moment, then it flows, and nothing of it is lost.

const FRAME := 1.0 / 90.0

var _spec := SlimeSpec.new()


func _drag(state: SlimeState, from: Vector2, to: Vector2, frames: int) -> SlimeState:
	for i in frames:
		state = SlimePhysics.step(state, {0: from.lerp(to, i / float(frames - 1))}, _spec, FRAME)
	return state


func _wait(state: SlimeState, seconds: float) -> SlimeState:
	for i in roundi(seconds / FRAME):
		state = SlimePhysics.step(state, {}, _spec, FRAME)
	return state


func _middle() -> int:
	return SlimeSpec.COUNT / 2


func test_a_quick_pull_springs_back_and_a_slow_one_stays() -> void:
	var quick := _drag(SlimeState.slab(_spec), Vector2.ZERO, Vector2(0.008, 0.0), 6)
	var pulled := quick.place[_middle()].x
	quick = _wait(quick, 1.0)
	expect_true(pulled > 0.004, "it goes with the finger")
	expect_true(quick.place[_middle()].x < pulled * 0.4, "it springs back")
	var slow := _drag(SlimeState.slab(_spec), Vector2.ZERO, Vector2(0.008, 0.0), 270)
	pulled = slow.place[_middle()].x
	slow = _wait(slow, 1.0)
	expect_true(slow.place[_middle()].x > pulled * 0.6, "it has flowed")


func test_the_slab_stays_in_its_dish_and_keeps_its_area() -> void:
	var state := SlimeState.slab(_spec)
	state = _drag(state, Vector2(-0.02, -0.03), Vector2(0.028, 0.045), 40)
	var least := INF
	for row in SlimeSpec.ROWS - 1:
		for column in SlimeSpec.COLUMNS - 1:
			var i := row * SlimeSpec.COLUMNS + column
			var a := state.place[i + 1] - state.place[i]
			var b := state.place[i + SlimeSpec.COLUMNS] - state.place[i]
			least = minf(least, -a.cross(b))
	expect_true(least > 0.0, "no part is folded over")
	for at in state.place:
		expect_true(absf(at.x) <= _spec.half.x + 1e-6 and absf(at.y) <= _spec.half.y + 1e-6)
	expect_eq(state.place[0], _spec.home(0))


func test_long_stirring_stays_sound() -> void:
	var state := SlimeState.slab(_spec)
	for i in 900:
		state = SlimePhysics.step(state, {0: Vector2(sin(i * 0.13) * 0.02, cos(i * 0.07) * 0.035)}, _spec, FRAME)
	for at in state.place:
		if not at.is_finite() or absf(at.x) > _spec.half.x + 1e-6:
			expect_true(false, "a piece left the dish")
			return
	expect_true(state.dents.size() <= SlimeSpec.DENTS)


func test_a_dent_quivers_then_levels_out() -> void:
	var state := _drag(SlimeState.slab(_spec), Vector2.ZERO, Vector2.ZERO, 180)
	var set_in := state.grabs[0].set_in
	expect_true(set_in > 0.5)
	var lowest := 1.0
	for i in 40:
		state = SlimePhysics.step(state, {}, _spec, FRAME)
		if not state.grabs.is_empty():
			lowest = minf(lowest, state.grabs[0].press)
	expect_true(lowest < -0.1, "it swings past flat")
	state = _wait(state, 3.0)
	expect_true(state.grabs.is_empty())
	expect_eq(state.dents.size(), 1)
	state = _wait(state, 90.0)
	expect_true(state.dents.is_empty(), "it is level again")


func test_a_risen_bubble_bursts_under_a_finger() -> void:
	var state := SlimePhysics.with_bubble(SlimeState.slab(_spec), Vector2(0.01, 0.01), 0.002, _spec)
	state = SlimePhysics.step(state, {0: Vector2(0.01, 0.01)}, _spec, FRAME)
	expect_eq(state.bubbles.size(), 1, "too deep yet")
	state = _wait(state, 7.0)
	state = SlimePhysics.step(state, {0: Vector2(0.01, 0.01)}, _spec, FRAME)
	expect_eq(state.bubbles.size(), 0)
	expect_eq(state.events[-1][0], SlimeState.Event.BURST)


func test_a_step_leaves_the_old_state_alone() -> void:
	var state := _drag(SlimeState.slab(_spec), Vector2.ZERO, Vector2(0.01, 0.0), 5)
	var place := state.place.duplicate()
	var at := state.grabs[0].at
	SlimePhysics.step(state, {0: Vector2(0.02, 0.0)}, _spec, FRAME)
	expect_true(state.place == place)
	expect_eq(state.grabs[0].at, at)


func test_bad_numbers_do_no_harm() -> void:
	var spec := SlimeSpec.from_dict({"touch": {"along": "x", "tears": -1}, "materials": {"pearl": {"stiffness": 0, "viscosity": 1e30}}}, "none")
	expect_true(spec.along > 0.0 and spec.tears > 0.0 and spec.forgets <= 5.0)
	var state := SlimePhysics.step(SlimeState.slab(spec), {0: Vector2(NAN, INF)}, spec, FRAME)
	expect_true(state.grabs[0].at.is_finite())
