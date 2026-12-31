extends TestSuite
## The magnetic slider as the player meets it.


class Sensor extends MotionSensor:
	var next := MotionReading.new()
	func read() -> MotionReading:
		return next


class Sound extends ToySound:
	var strikes := []
	func strike(strength: float, _side := 0.0) -> void:
		strikes.append(strength)


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 90.0

var _sensor: Sensor
var _sound: Sound
var _bumps: Bumps


func _toy(material := "titanium") -> SliderToy:
	_sensor = Sensor.new()
	_sound = Sound.new()
	_bumps = Bumps.new()
	var toy := SliderToy.new(_sensor, _sound, _bumps)
	toy.dress(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/slider.json")), material)
	return toy


func _run(toy: SliderToy, seconds: float) -> void:
	for i in roundi(seconds / FRAME):
		toy.advance(FRAME)


func _push(toy: SliderToy, by: Vector2, seconds: float) -> void:
	var from := toy.state.place
	expect_true(toy.press(0, from))
	var frames := roundi(seconds / FRAME)
	for i in frames:
		toy.move(0, from + by * (i + 1.0) / frames)
		toy.advance(FRAME)
	toy.lift(0)
	_run(toy, 0.4)


func test_one_push_is_one_snap() -> void:
	for material: String in SliderSpec.MATERIALS:
		for seconds: float in [0.12, 0.4]:
			var toy := _toy(material)
			_push(toy, Vector2(0.0, 0.0105), seconds)
			expect_true(toy.state.place.distance_to(toy.spec.seat(2)) < 0.001, "%s in %.2f s: %s" % [material, seconds, toy.state.place])
			expect_eq(_bumps.all.size(), 1, "%s in %.2f s is felt once" % [material, seconds])
			expect_true(_sound.strikes.max() > 0.25, "%s: %s" % [material, _sound.strikes])
			expect_true(toy.is_resting(), material)


func test_an_ordinary_swipe_goes_all_the_way() -> void:
	var toy := _toy()
	toy.state.place = toy.spec.seat(0)
	_push(toy, Vector2(0.0, 0.031), 0.35)
	expect_true(toy.state.place.distance_to(toy.spec.seat(3)) < 0.001, "%s" % toy.state.place)
	expect_eq(_bumps.all.size(), 3, "three places, three snaps")


func test_a_quick_flick_is_enough() -> void:
	var toy := _toy()
	_push(toy, Vector2(0.0, 0.010), 0.06)
	expect_true(toy.state.place.distance_to(toy.spec.seat(2)) < 0.001, "%s" % toy.state.place)


func test_holding_it_still_is_silent() -> void:
	var toy := _toy()
	toy.press(0, toy.state.place)
	toy.move(0, toy.state.place + Vector2(0.0, 0.003))
	_run(toy, 0.3)
	_sound.strikes.clear()
	_bumps.all.clear()
	_run(toy, 4.0)
	expect_eq(_sound.strikes.size() + _bumps.all.size(), 0)


func test_a_finger_beside_it_misses() -> void:
	var toy := _toy()
	expect_false(toy.press(0, toy.state.place + Vector2(toy.spec.half.x + 0.008, 0.0)))
	expect_false(toy.is_held())


func test_a_finger_far_away_cannot_pull_it_off() -> void:
	var toy := _toy()
	_push(toy, Vector2(0.3, 0.3), 0.2)
	expect_true(toy.state.place.distance_to(toy.spec.seat(3, 1)) < 0.0015, "%s" % toy.state.place)


func test_sideways_is_mentioned_once_it_is_known_along() -> void:
	var toy := _toy()
	expect_eq(toy.advice(), "")
	for i in 5:
		_push(toy, Vector2(0.0, 0.0105), 0.15)
		_push(toy, Vector2(0.0, -0.0105), 0.15)
	expect_true(toy.advice() != "")
	_push(toy, Vector2(0.0135, 0.0), 0.2)
	expect_eq(toy.advice(), "")


func test_the_loose_magnets_rattle_when_shaken() -> void:
	var toy := _toy()
	_sensor.next.jolt = 25.0
	_run(toy, 0.5)
	expect_true(_sound.strikes.size() >= 4 and _sound.strikes.size() <= 8, "%d" % _sound.strikes.size())
	expect_eq(_bumps.all.size(), 0)


func test_it_plays_by_itself_silently_on_the_home_page() -> void:
	var toy := _toy()
	var seen := {}
	for i in int(8.0 / FRAME):
		toy.show_off(MotionReading.new(), FRAME)
		for seat: int in [1, 2]:
			if toy.state.place.distance_to(toy.spec.seat(seat)) < 0.001:
				seen[seat] = seen.get(seat, 0) + 1
	expect_true(seen.get(1, 0) > 100 and seen.get(2, 0) > 100, "%s" % seen)
	expect_eq(_sound.strikes.size() + _bumps.all.size(), 0)


func test_it_greets_with_one_snap_that_is_only_heard() -> void:
	var toy := _toy()
	toy.greet()
	expect_false(toy.is_resting())
	_run(toy, 1.5)
	expect_true(toy.state.place.distance_to(toy.spec.seat(2)) < 0.001)
	expect_true(_sound.strikes.max() > 0.2, "%s" % [_sound.strikes])
	expect_eq(_bumps.all.size(), 0)
	expect_true(toy.is_resting())


func test_a_touch_ends_the_greeting() -> void:
	var toy := _toy()
	toy.greet()
	_run(toy, 0.6)
	toy.press(0, toy.state.place)
	toy.lift(0)
	_run(toy, 1.0)
	expect_true(toy.is_resting())


func test_a_push_far_from_the_middle_still_works_and_ends_straight() -> void:
	for off: Vector2 in [Vector2(0.0, 0.0125), Vector2(0.01, -0.016), Vector2(-0.01, 0.018)]:
		for way: Vector2 in [Vector2(0.0135, 0.0), Vector2(0.0, 0.0105)]:
			var toy := _toy()
			var from := toy.state.place + off
			toy.press(0, from)
			for i in 22:
				toy.move(0, from + way * (i + 1.0) / 22.0)
				toy.advance(FRAME)
			toy.lift(0)
			_run(toy, 0.5)
			var goal := toy.spec.seat(1, 1) if way.x > 0.0 else toy.spec.seat(2)
			expect_true(toy.state.place.distance_to(goal) < 0.0015, "from %s by %s: %s" % [off, way, toy.state.place])
			expect_true(absf(toy.state.angle) < 0.045, "from %s by %s: twisted %.3f" % [off, way, toy.state.angle])
			expect_true(_bumps.all.size() >= 1 and _bumps.all.size() <= 2, "%d taps" % _bumps.all.size())
