extends TestSuite
## The singing bowl behaves as the measured ones do (docs/bowl-plan.md).

const FRAME := 1.0 / 90.0


func _spec(material := "bronze") -> BowlSpec:
	return BowlSpec.from_dict(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/bowl.json")), material)


## Rubs it at one speed (m/s along the rim).
func _rub(state: BowlState, spec: BowlSpec, speed: float, seconds: float, frame := FRAME) -> BowlState:
	for i in roundi(seconds / frame):
		state = BowlPhysics.step(state, true, wrapf(i * frame * speed / spec.radius, -PI, PI), speed, false, spec, frame)
	return state


func _wait(state: BowlState, spec: BowlSpec, seconds: float, stopped := false) -> BowlState:
	for i in roundi(seconds / FRAME):
		state = BowlPhysics.step(state, false, 0.0, 0.0, stopped, spec, FRAME)
	return state


func test_a_strike_sounds_every_note_and_each_fades_at_its_own_pace() -> void:
	for material: String in BowlSpec.MATERIALS:
		var spec := _spec(material)
		var struck := BowlPhysics.strike(BowlState.new(), 0.4, 1.0, spec)
		var later := _wait(struck, spec, 5.0)
		for i in BowlSpec.NOTES:
			_near(linear_to_db(struck.strength(i)), spec.levels[i], 0.1)
			_near(linear_to_db(struck.strength(i)) - linear_to_db(later.strength(i)), spec.fades[i] * 5.0, 0.3)


func test_a_soft_strike_is_duller() -> void:
	var spec := _spec()
	var soft := BowlPhysics.strike(BowlState.new(), 0.0, 0.1, spec)
	var hard := BowlPhysics.strike(BowlState.new(), 0.0, 1.0, spec)
	expect_true(soft.strength(3) / soft.strength(0) < 0.5 * hard.strength(3) / hard.strength(0))


func test_rubbing_grows_one_note_in_about_four_seconds() -> void:
	var spec := _spec()
	var one := _rub(BowlState.new(), spec, 0.2, 1.0)
	var four := _rub(BowlState.new(), spec, 0.2, 4.0)
	var ten := _rub(BowlState.new(), spec, 0.2, 10.0)
	expect_true(one.strength(0) < 0.3 * ten.strength(0), "after 1 s %.2f" % one.strength(0))
	expect_true(four.strength(0) > 0.75 * ten.strength(0), "after 4 s %.2f of %.2f" % [four.strength(0), ten.strength(0)])
	expect_true(ten.strength(0) > 0.6 and ten.strength(0) <= 1.0)
	for i in range(1, BowlSpec.NOTES):
		expect_eq(ten.strength(i), 0.0)


func test_the_ellipse_turns_with_the_mallet() -> void:
	var spec := _spec()
	var state := _rub(BowlState.new(), spec, 0.2, 5.0)
	var mallet := 5.0 * 0.2 / spec.radius
	expect_true(absf(wrapf(2.0 * (state.points() - mallet), -PI, PI)) < 1.6)


func test_rushing_chatters_and_robs_the_note() -> void:
	var spec := _spec()
	var state := _rub(BowlState.new(), spec, 0.2, 6.0)
	var full := state.strength(0)
	var knocks := 0
	for i in 90:
		state = BowlPhysics.step(state, true, 0.0, spec.chatters * 1.3, false, spec, FRAME)
		knocks += state.knocks
	expect_true(knocks > 15 and knocks < 30, "%d knocks a second" % knocks)
	expect_true(state.strength(0) < full * 0.3)


func test_too_slow_does_not_sing() -> void:
	var spec := _spec()
	expect_true(_rub(BowlState.new(), spec, 0.01, 5.0).strength(0) < 0.01)


func test_a_resting_finger_stops_it() -> void:
	var spec := _spec()
	var struck := BowlPhysics.strike(BowlState.new(), 0.0, 1.0, spec)
	expect_true(_wait(struck, spec, 1.5, true).strength(0) < 0.01)
	expect_true(_wait(struck, spec, 1.5).strength(0) > 0.7)
	expect_true(_wait(struck, spec, 100.0).is_still(), "it ends by itself")


func test_it_is_the_same_at_every_frame_rate() -> void:
	var spec := _spec()
	var quick := _rub(BowlState.new(), spec, 0.2, 3.0, 1.0 / 120.0).strength(0)
	_near(_rub(BowlState.new(), spec, 0.2, 3.0, 1.0 / 30.0).strength(0), quick, 0.06)


func test_the_ripples_are_as_far_apart_as_on_real_water() -> void:
	# Waves held by surface tension at 361 Hz are about 1.5 mm long.
	_near(_spec().ripple(), 0.00152, 0.0002)


func test_bad_numbers_are_refused() -> void:
	var spec := BowlSpec.from_dict({"materials": {"bronze": {"notes": [1e9, "x", null, -4, NAN], "fades": "no", "levels": [1], "radius": INF}}, "rub": 4}, "gold")
	for i in BowlSpec.NOTES:
		expect_true(is_finite(spec.hertz[i]) and spec.hertz[i] >= 60.0 and spec.hertz[i] <= 12000.0)
	expect_true(is_finite(spec.radius) and spec.radius <= 0.3)
	expect_eq(spec.fades.size(), BowlSpec.NOTES)


func _near(actual: float, wanted: float, within: float) -> void:
	expect_true(absf(actual - wanted) <= within, "%.5f, wanted %.5f" % [actual, wanted])
