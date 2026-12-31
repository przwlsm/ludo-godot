extends TestSuite
## The singing bowl as the player meets it.


class Sensor extends MotionSensor:
	var next := MotionReading.new()
	func read() -> MotionReading:
		return next


class Sound extends ToySound:
	var strikes := []
	var now := PackedFloat32Array()
	func strike(strength: float, _side := 0.0) -> void:
		strikes.append(strength)
	func tones(values: PackedFloat32Array) -> void:
		now = values


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 90.0

var _sound: Sound
var _bumps: Bumps


func _toy() -> BowlToy:
	_sound = Sound.new()
	_bumps = Bumps.new()
	var sensor := Sensor.new()
	sensor.next.gravity = Vector3(0.0, 0.0, -9.8)
	var toy := BowlToy.new(sensor, _sound, _bumps)
	toy.dress(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/bowl.json")), "bronze")
	return toy


func _run(toy: BowlToy, seconds: float) -> void:
	for i in roundi(seconds / FRAME):
		toy.advance(FRAME)


func _jolt(toy: BowlToy, much: float) -> void:
	(toy._sensor as Sensor).next.jolt = much


## Circles the rim, so many seconds for each turn.
func _circle(toy: BowlToy, turn: float, seconds: float) -> void:
	for i in roundi(seconds / FRAME):
		toy.move(0, Vector2.from_angle(i * FRAME * TAU / turn) * toy.spec.shown)
		toy.advance(FRAME)


func test_a_tap_strikes_it_once_and_it_rings_on() -> void:
	var toy := _toy()
	expect_true(toy.press(0, Vector2(toy.spec.shown, 0.0)))
	_run(toy, 0.1)
	toy.lift(0)
	expect_eq(_sound.strikes.size(), 1)
	expect_eq(_bumps.all.size(), 1)
	_run(toy, 5.0)
	expect_true(toy.state.strength(0) > 0.05, "%.2f" % toy.state.strength(0))
	expect_eq(_bumps.all.size(), 1, "nothing buzzes while it rings")
	expect_false(toy.is_resting())


func test_circling_slowly_makes_it_sing_without_knocks() -> void:
	var toy := _toy()
	toy.press(0, Vector2(toy.spec.shown, 0.0))
	_circle(toy, 1.8, 6.0)
	expect_true(toy.state.strength(0) > 0.6, "%.2f" % toy.state.strength(0))
	expect_eq(_sound.strikes.size(), 1, "only the first touch")
	expect_eq(toy.advice(), "")


func test_circling_too_fast_rattles_and_says_so() -> void:
	var toy := _toy()
	toy.press(0, Vector2(toy.spec.shown, 0.0))
	_circle(toy, 0.33, 1.5)
	expect_true(_sound.strikes.size() > 10, "%d knocks" % _sound.strikes.size())
	expect_true(toy.advice() != "")


func test_holding_it_still_quiets_it() -> void:
	var toy := _toy()
	toy.press(0, Vector2(toy.spec.shown, 0.0))
	_run(toy, 0.1)
	toy.lift(0)
	_run(toy, 0.5)
	toy.press(0, Vector2(0.0, toy.spec.shown))
	_run(toy, 2.5)
	expect_true(toy.state.strength(0) < 0.01)
	expect_eq(_bumps.all.size(), 1)


func test_a_real_tap_strikes_a_ringing_bowl_again() -> void:
	var toy := _toy()
	toy.greet()
	_jolt(toy, 5.0)
	toy.press(0, Vector2(toy.spec.shown, 0.0))
	_run(toy, 0.1)
	expect_eq(_bumps.all.size(), 1)
	expect_true(_sound.strikes.max() > 0.2)


func test_the_notes_never_overload_and_stay_within_what_the_sound_takes() -> void:
	var toy := _toy()
	for knock in 12:
		toy.press(0, Vector2(toy.spec.shown, 0.0))
		_run(toy, 0.05)
		toy.lift(0)
		expect_true(_sound.now.size() % 3 == 0 and _sound.now.size() <= 48)
		var left := 0.0
		for i in range(1, _sound.now.size(), 3):
			left += absf(_sound.now[i])
		expect_true(left < 1.0, "%.2f" % left)


func test_far_from_the_bowl_nothing_happens() -> void:
	var toy := _toy()
	expect_false(toy.press(0, Vector2(0.0, toy.spec.shown * 2.5)))


func test_it_comes_to_rest() -> void:
	var toy := _toy()
	toy.greet()
	_run(toy, 65.0)
	expect_true(toy.is_resting())
