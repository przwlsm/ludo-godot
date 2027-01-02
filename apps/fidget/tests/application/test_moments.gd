extends TestSuite
## The daily moments: one for each toy, and each can really be done.

const FRAME := 1.0 / 60.0


func _toys() -> Dictionary:
	var app: Node = load("res://src/config/app.gd").new()
	var toys := {}
	for kind: ToyKind in app.toys:
		var toy: Toy = kind.make_toy.call(MotionSensor.new(), ToySound.new(), ToyHaptics.new())
		toy.dress(JSON.parse_string(FileAccess.get_file_as_string(kind.data_path)), kind.materials[0])
		toys[kind.id] = toy
	app.free()
	return toys


func _moment(toy: String) -> Moment:
	for moment in Moments.all():
		if moment.toy == toy:
			return moment
	return null


func test_every_toy_has_one_and_it_starts_undone() -> void:
	var toys := _toys()
	expect_eq(Moments.all().size(), toys.size())
	for toy: String in toys:
		var moment := _moment(toy)
		expect_true(moment != null, toy)
		expect_true(GardenPlan.KINDS.has(toy), "%s has a flower" % toy)
		toys[toy].advance(FRAME)
		expect_false(moment.watch(toys[toy], FRAME), "%s is not done by itself" % toy)


func test_every_toy_comes_before_one_comes_again() -> void:
	var all := Moments.all().size()
	for round_of in [0, 1300]:
		var seen := {}
		for day in all:
			seen[Moments.for_day(round_of * all + day).toy] = true
		expect_eq(seen.size(), all)
	for day in 200:
		expect_true(Moments.for_day(20000 + day).toy != Moments.for_day(20001 + day).toy)


## Plays with a finger that goes where `path` says until the moment is done.
func _play(toy: String, seconds: float, path: Callable) -> Moment:
	var player: Toy = _toys()[toy]
	var moment := _moment(toy)
	player.advance(FRAME)
	moment.watch(player, FRAME)
	var down := false
	for i in roundi(seconds / FRAME):
		var at: Vector2 = path.call(i * FRAME)
		if at == Vector2.INF:
			if down:
				player.lift(0)
			down = false
		elif down:
			player.move(0, at)
		else:
			down = player.press(0, at)
		player.advance(FRAME)
		if moment.watch(player, FRAME):
			break
	return moment


func test_the_slider_can_be_snapped() -> void:
	var done := _play("slider", 40.0, func(t: float) -> Vector2: return Vector2(0.0, 0.019 * sin(t * 5.0)))
	expect_eq(done.share, 1.0, "%f" % done.share)


func test_drawing_and_kneading_count_while_the_finger_is_down() -> void:
	for toy: String in ["sand", "slime", "ferro"]:
		var done := _play(toy, 24.0, func(t: float) -> Vector2: return Vector2(0.012 * sin(t), 0.02 * cos(t * 0.7)))
		expect_eq(done.share, 1.0, "%s %f" % [toy, done.share])


func test_rings_on_the_water() -> void:
	var done := _play("water", 12.0, func(t: float) -> Vector2: return Vector2(0.0, 0.01) if fmod(t, 1.0) > 0.6 else Vector2.INF)
	expect_eq(done.share, 1.0, "%f" % done.share)


func test_the_gyro_ball_lights_all_its_lamps() -> void:
	var done := _play("gyroball", 40.0, func(t: float) -> Vector2: return Vector2(-0.02 + t * 0.3, 0.0) if t < 0.12 else Vector2.from_angle(t * TAU * 3.0) * 0.024)
	expect_eq(done.share, 1.0, "%f" % done.share)
