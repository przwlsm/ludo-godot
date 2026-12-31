extends TestSuite
## The music box's comb, pins and clockwork.

const FRAME := 1.0 / 90.0


func _data() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/musicbox.json"))


func _spec(tune := "lullaby") -> MusicboxSpec:
	return MusicboxSpec.from_dict(_data(), tune)


func test_every_note_of_every_tune_has_its_pin() -> void:
	for tune: String in MusicboxSpec.MATERIALS:
		var spec := _spec(tune)
		var notes := 0
		for word: String in _data().materials[tune].tune.split(" "):
			notes += 0 if word.begins_with("r") else 1
		expect_eq(spec.pin_at.size(), notes, tune)
		expect_true(spec.title != "")
		expect_true(spec.pin_at[0] == 0.0 and spec.pin_at[-1] < 1.0)


func test_the_comb_has_the_planned_notes() -> void:
	var spec := _spec()
	for pair: Array in [[0, 587.0], [1, 784.0], [11, 1319.0], [17, 2093.0]]:
		expect_true(absf(spec.hertz[pair[0]] - pair[1]) < 1.5, "%s: %f" % [pair, spec.hertz[pair[0]]])


func test_it_plays_for_minutes_and_slows_like_the_recorded_ones() -> void:
	var spec := _spec()
	var state := MusicboxState.new()
	state.wound = spec.holds
	state.speed = MusicboxPhysics.speed_at(state.wound, spec)
	var first := 1.0 / state.speed
	var time := 0.0
	var notes := 0
	while state.wound > 0.0 and time < 400.0:
		state = MusicboxPhysics.step(state, 0.0, false, spec, 1.0 / 30.0)
		notes += state.plucked.size()
		time += 1.0 / 30.0
	expect_true(time > 120.0 and time < 180.0, "%f s" % time)
	expect_eq(notes, spec.pin_at.size() * 8)
	var late := 1.0 / MusicboxPhysics.speed_at(1.0, spec)
	expect_true(late / first > 1.1 and late / first < 1.25, "loses %f" % (late / first))
	expect_true(1.0 / MusicboxPhysics.speed_at(0.08, spec) > first * 1.5, "sags in the end")


func test_no_note_is_lost_or_doubled_at_any_frame_rate() -> void:
	var spec := _spec("elise")
	for frame: float in [1.0 / 120.0, 1.0 / 37.0, 0.05]:
		var state := MusicboxState.new()
		state.wound = 1.0
		var heard := []
		for i in 4000:
			state = MusicboxPhysics.step(state, 0.0, false, spec, frame)
			for pluck in state.plucked:
				heard.append(int(pluck.x))
		expect_eq(heard, Array(spec.pin_tooth))


func test_the_key_winds_one_way_until_it_is_full() -> void:
	var spec := _spec()
	var state := MusicboxPhysics.step(MusicboxState.new(), -2.0, false, spec, FRAME)
	expect_eq(state.wound, 0.0)
	var clicks := 0
	for i in 100:
		state = MusicboxPhysics.step(state, TAU / 100.0, true, spec, FRAME)
		clicks += state.clicks
	expect_true(clicks >= 11 and clicks <= 12)
	expect_true(absf(state.wound - 2.75) < 0.02)
	for i in 60:
		state = MusicboxPhysics.step(state, 1.0, true, spec, FRAME)
	expect_true(state.full)
	expect_true(state.wound <= spec.holds)


func test_a_finger_on_the_cylinder_stops_it() -> void:
	var spec := _spec()
	var state := MusicboxState.new()
	state.wound = 4.0
	for i in 60:
		state = MusicboxPhysics.step(state, 0.0, false, spec, FRAME)
	expect_true(state.speed > 0.03)
	for i in 60:
		state = MusicboxPhysics.step(state, 0.0, true, spec, FRAME)
	expect_eq(state.speed, 0.0)
	expect_true(state.wound > 3.8)


func test_bad_data_does_no_harm() -> void:
	var spec := MusicboxSpec.from_dict({"comb": ["H9", 4, null], "materials": {"lullaby": {"turn": -1, "tune": "Q:1 C4 C4:x :: E4:1e9 ", "title": 3}}}, "none")
	expect_eq(spec.hertz.size(), MusicboxSpec.TEETH)
	expect_eq(spec.title, "")
	var state := MusicboxPhysics.step(MusicboxState.new(), NAN, false, spec, FRAME)
	expect_eq(state.wound, 0.0)
	for name: String in ["", "C", "C#", "Cb4", "C##4", "c4", "C44x"]:
		expect_eq(MusicboxSpec.steps_of(name), -1, name)
