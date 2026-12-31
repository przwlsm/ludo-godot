extends TestSuite
## The cradle against what real ones do. Decay: a steel toy cradle filmed by
## Chad Orzel (scienceblogs.com, 2015): the end ball's height falls by a factor
## e every 9.7 s, about 3% of the energy a bounce.

const FRAME := 1.0 / 60.0
const AUDIBLE := 0.03  # m/s, "quietest" in the data file


func _spec(material := "steel") -> CradleSpec:
	return CradleSpec.from_dict(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/cradle.json")), material)


func _lifted(angles: Array) -> CradleState:
	var state := CradleState.new()
	for i in 5:
		state.angle[i] = angles[i]
	return state


## Runs until just after the first clicks, when the far balls are out.
func _after_click(state: CradleState, spec: CradleSpec) -> CradleState:
	var clicked := false
	for i in 200:
		state = CradlePhysics.step(state, CradleInput.new(), spec, FRAME)
		clicked = clicked or state.click > 0.0
		if clicked and state.click == 0.0:
			return state
	return state


func _energy(state: CradleState, spec: CradleSpec) -> float:
	var sum := 0.0
	for i in 5:
		sum += 0.5 * pow(state.speed[i] * spec.real_string, 2.0) + 9.81 * spec.real_string * (1.0 - cos(state.angle[i]))
	return sum


func test_as_many_go_out_as_come_in() -> void:
	for count in [1, 2, 3, 4]:
		var angles := [0.0, 0.0, 0.0, 0.0, 0.0]
		for i in count:
			angles[i] = -0.5
		var state := _after_click(_lifted(angles), _spec())
		for i in 5:
			var out: bool = i >= 5 - count
			expect_true((state.speed[i] * _spec().real_string > 0.25) == out, "%d in: ball %d moves at %.3f" % [count, i, state.speed[i]])


func test_it_works_from_the_right_too() -> void:
	var state := _after_click(_lifted([0.0, 0.0, 0.0, 0.5, 0.5]), _spec())
	expect_true(state.speed[0] < -2.5 and state.speed[1] < -2.5 and absf(state.speed[3]) < 0.3, "%s" % state.speed)
	

func test_the_swing_takes_as_long_as_a_real_pendulum() -> void:
	var spec := _spec()
	var state := _lifted([-0.1, -0.1, -0.1, -0.1, -0.1])
	var crossings := []
	var before := state.angle[2]
	for i in 600:
		state = CradlePhysics.step(state, CradleInput.new(), spec, 1.0 / 240.0)
		if before < 0.0 and state.angle[2] >= 0.0:
			crossings.append(i / 240.0)
		before = state.angle[2]
	var period: float = crossings[1] - crossings[0]
	var real := TAU * sqrt(spec.real_string / 9.81)
	expect_true(absf(period - real) < 0.01, "%.3f s, a real one %.3f s" % [period, real])


func test_steel_fades_like_the_filmed_one() -> void:
	var spec := _spec()
	var state := _lifted([-0.5, 0.0, 0.0, 0.0, 0.0])
	var highest := [0.0, 0.0]
	for i in int(12.0 / FRAME):
		state = CradlePhysics.step(state, CradleInput.new(), spec, FRAME)
		var time := i * FRAME
		var height := 1.0 - cos(maxf(0.0, state.angle[4]))
		if time < 0.6:
			highest[0] = maxf(highest[0], height)
		elif time > 9.7 and time < 10.4:
			highest[1] = maxf(highest[1], height)
	var left: float = highest[1] / highest[0]
	expect_true(left > 0.29 and left < 0.45, "after 9.7 s %.2f of the height is left, filmed 0.37" % left)


func test_energy_never_grows_at_any_frame_rate() -> void:
	for fps: float in [30.0, 60.0, 90.0, 120.0]:
		var spec := _spec()
		var state := _lifted([-0.6, -0.6, 0.0, 0.0, 0.3])
		var most := _energy(state, spec)
		for i in int(fps * 6.0):
			state = CradlePhysics.step(state, CradleInput.new(), spec, 1.0 / fps)
			expect_true(_energy(state, spec) < most * 1.01, "%d fps gains energy" % fps)
			for b in 4:
				if state.angle[b] - state.angle[b + 1] > 1e-6:
					failures.append("balls %d and %d overlap" % [b, b + 1])
					return
			most = minf(most, _energy(state, spec) * 1.01)


func test_it_comes_to_rest_and_stays() -> void:
	var state := _lifted([-0.5, 0.0, 0.0, 0.0, 0.0])
	var calm := CradleInput.new()
	calm.hand_over = true
	for i in 1200:
		state = CradlePhysics.step(state, calm, _spec(), FRAME)
	expect_true(state.liveliest() < 0.001, "%.5f" % state.liveliest())


func test_a_held_ball_pushes_the_others_along() -> void:
	var input := CradleInput.new()
	input.held = {1: -0.4}
	var state := CradleState.new()
	for i in 60:
		state = CradlePhysics.step(state, input, _spec(), FRAME)
	expect_true(absf(state.angle[1] + 0.4) < 0.01, "ball 1 is under the finger")
	expect_true(state.angle[0] <= state.angle[1] + 1e-6, "ball 0 is pushed ahead of it")
	expect_true(absf(state.angle[2]) < 0.05, "the rest stay")


func test_tilting_the_phone_swings_the_row() -> void:
	var input := CradleInput.new()
	input.pull = Vector2.from_angle(-PI / 2.0 + 0.3) * 9.81
	input.hand_over = true
	var state := CradleState.new()
	for i in 900:
		state = CradlePhysics.step(state, input, _spec(), FRAME)
	for i in 5:
		expect_true(absf(state.angle[i] - 0.3) < 0.01, "ball %d hangs at %.3f" % [i, state.angle[i]])


func test_a_harder_material_clicks_on_for_longer() -> void:
	var left := {}
	for material: String in ["steel", "stone"]:
		var state := _lifted([-0.5, 0.0, 0.0, 0.0, 0.0])
		for i in 300:
			state = CradlePhysics.step(state, CradleInput.new(), _spec(material), FRAME)
		left[material] = _energy(state, _spec(material))
	expect_true(left.steel > left.stone * 1.2, "%s" % left)


func test_balls_that_rest_against_each_other_are_silent() -> void:
	for lean: float in [0.0, 0.3, -0.3]:
		for held: Array in [[0, 0.25], [2, -0.3], [4, -0.2], [1, 0.4]]:
			var input := CradleInput.new()
			input.pull = Vector2.from_angle(-PI / 2.0 + lean) * 9.81
			var state := CradleState.new()
			var clicks := 0
			for i in 900:
				# A finger trembles a little, about ten times a second.
				input.held = {held[0]: held[1] * minf(1.0, i / 60.0) + 0.004 * sin(i * 0.7)}
				state = CradlePhysics.step(state, input, _spec(), 1.0 / 90.0)
				clicks += 1 if i > 600 and state.click > AUDIBLE else 0
			expect_true(clicks <= 2, "leaning %.1f, held %s: %d clicks in 3 s" % [lean, held, clicks])
