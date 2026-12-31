extends TestSuite
## The bubbles against the physics of real rubber domes (docs/bubbles-plan.md).

const FRAME := 1.0 / 90.0


func _spec(material := "candy") -> BubbleSpec:
	return BubbleSpec.from_dict(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/bubbles.json")), material)


## Presses bubble 5 for a while and lets go. Returns [state, seconds until it
## snapped or -1, how fast].
func _press(spec: BubbleSpec, seconds: float, off := 0.0, state := BubbleState.new(), behind := false) -> Array:
	var when := -1.0
	var fast := 0.0
	var time := 0.0
	while time < seconds + 0.3:
		var held := {5: off} if time < seconds else {}
		state = BubblePhysics.step(state, {} if behind else held, held if behind else {}, spec, 0.001)
		time += 0.001
		if not state.snapped.is_empty() and when < 0.0:
			when = time
			fast = state.snapped[0][1]
	return [state, when, fast]


func test_the_push_is_what_the_formula_for_rubber_shells_gives() -> void:
	var spec := _spec()
	var most := 0.0
	for i in 200:
		most = maxf(most, BubblePhysics.resistance(spec.high * 2.0 * i / 200.0, spec))
	var unit := spec.modulus * pow(spec.wall, 3.0) / spec.ball()
	expect_true(most / unit > 5.3 and most / unit < 8.5, "%.1f units, real shells 5.3-8.5" % (most / unit))
	expect_true(most > 1.0 and most < 4.0, "%.2f N" % most)
	expect_true(spec.snap_depth() / spec.wall > 1.8 and spec.snap_depth() / spec.wall < 4.5)


func test_every_material_can_be_popped_with_a_finger() -> void:
	for material: String in BubbleSpec.MATERIALS:
		var spec := _spec(material)
		var made := _press(spec, 0.15)
		expect_true(made[0].is_down(5), "%s stays down" % material)
		expect_true(made[1] > 0.01 and made[1] < 0.045, "%s gives way after %.0f ms" % [material, made[1] * 1000.0])
		expect_true(spec.note() > 300.0 and spec.note() < 1000.0, "%s sounds at %.0f Hz" % [material, spec.note()])


func test_a_light_tap_only_dents_it() -> void:
	var spec := _spec()
	var made := _press(spec, 0.008)
	expect_true(not made[0].is_down(5), "back up")
	expect_true(made[1] < 0.0, "no snap")
	expect_true(BubblePhysics.is_calm(made[0], 5, spec), "and still again")


func test_the_snap_itself_takes_under_five_milliseconds() -> void:
	var spec := _spec()
	var state := BubbleState.new()
	var began := -1.0
	var ended := -1.0
	for i in 2000:
		state = BubblePhysics.step(state, {5: 0.0}, {}, spec, 0.0001)
		if began < 0.0 and state.depth[5] > spec.snap_depth():
			began = i * 0.0001
		if ended < 0.0 and state.depth[5] > spec.high * 1.9:
			ended = i * 0.0001
	expect_true(ended - began > 0.0002 and ended - began < 0.005, "%.1f ms" % ((ended - began) * 1000.0))


func test_the_rim_is_harder_to_push_than_the_middle() -> void:
	var spec := _spec()
	expect_true(_press(spec, 0.15, spec.radius)[1] > _press(spec, 0.15)[1])


func test_it_comes_up_when_pushed_from_behind() -> void:
	var spec := _spec()
	var down: BubbleState = _press(spec, 0.15)[0]
	var made := _press(spec, 0.15, 0.0, down, true)
	expect_true(not made[0].is_down(5) and made[2] < 0.0, "up, with a snap upwards")


func test_the_same_at_any_frame_rate() -> void:
	var spec := _spec()
	for fps: float in [30.0, 60.0, 90.0, 120.0]:
		var state := BubbleState.new()
		var snaps := 0
		for i in int(fps * 0.6):
			state = BubblePhysics.step(state, {5: 0.001} if i < fps * 0.2 else {}, {}, spec, 1.0 / fps)
			snaps += state.snapped.size()
		expect_eq(snaps, 1, "%d fps" % fps)
		expect_true(BubblePhysics.is_calm(state, 5, spec) and state.is_down(5), "%d fps" % fps)


func test_turning_over_twice_changes_nothing() -> void:
	var spec := _spec()
	var state: BubbleState = _press(spec, 0.15)[0]
	var other := state.turned_over(spec)
	expect_eq(other.count_down(), BubbleSpec.COUNT - 1)
	expect_true(not other.is_down(6), "bubble 5 is bubble 6 from behind")
	expect_eq(other.turned_over(spec).depth, state.depth)


func test_a_place_finds_its_bubble() -> void:
	var spec := _spec()
	for i in BubbleSpec.COUNT:
		expect_eq(spec.at(spec.middle(i) + Vector2(0.004, -0.003)), i)
	expect_eq(spec.at(spec.middle(0) + Vector2(1.0, -1.0) * spec.pitch * 0.5), -1)
	expect_eq(spec.at(Vector2(0.2, 0.0)), -1)
