extends TestSuite
## The tray of balls as the player meets it.


class Sensor extends MotionSensor:
	var next := MotionReading.new()
	func read() -> MotionReading:
		return next


class Sound extends ToySound:
	var clicks := []
	var knocks := []
	func strike(strength: float, _side := 0.0) -> void:
		clicks.append(strength)
	func pop(strength: float, _side: float, _note: float, _ring: float) -> void:
		knocks.append(strength)


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 90.0

var _sensor: Sensor
var _sound: Sound
var _bumps: Bumps


func _toy() -> BallsToy:
	_sensor = Sensor.new()
	_sound = Sound.new()
	_bumps = Bumps.new()
	var toy := BallsToy.new(_sensor, _sound, _bumps)
	toy.dress(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/balls.json")), "steel")
	return toy


func _run(toy: BallsToy, seconds: float) -> void:
	for i in roundi(seconds / FRAME):
		toy.advance(FRAME)


func test_on_a_level_table_nothing_moves() -> void:
	var toy := _toy()
	_run(toy, 1.0)
	expect_true(toy.is_resting())
	expect_eq(_sound.clicks.size() + _sound.knocks.size(), 0)


func test_tilting_rolls_them_down_with_clicks_and_then_quiet() -> void:
	var toy := _toy()
	_sensor.next.gravity = Vector3(5.0, 0.0, 8.4)  # the left side is lower
	_run(toy, 3.0)
	for i in BallsSpec.COUNT:
		expect_true(toy.state.place[i].x < 0.0, "%d at %s" % [i, toy.state.place[i]])
	expect_true(_sound.clicks.size() > 2 and _sound.knocks.size() > 0)
	_sound.clicks.clear()
	_sound.knocks.clear()
	_bumps.all.clear()
	_run(toy, 3.0)
	expect_true(_sound.clicks.size() + _sound.knocks.size() < 3, "resting in the corner: %d and %d" % [_sound.clicks.size(), _sound.knocks.size()])
	expect_eq(_bumps.all.size(), 0)


func test_shaking_hard_is_no_buzz() -> void:
	var toy := _toy()
	for i in 270:
		_sensor.next.push = Vector3(18.0 * signf(sin(i * 0.35)), 12.0 * signf(cos(i * 0.21)), 0.0)
		toy.advance(FRAME)
	expect_true(_bumps.all.size() > 3 and _bumps.all.size() <= 23, "%d taps in 3 s" % _bumps.all.size())


func test_a_finger_takes_a_ball_and_flicks_it() -> void:
	var toy := _toy()
	var from := toy.state.place[3]
	toy.press(0, from)
	for i in 8:
		toy.move(0, from + Vector2(0.0, 0.003 * (i + 1)))
		toy.advance(FRAME)
	toy.lift(0)
	toy.advance(FRAME)
	expect_true(toy.state.speed[3].y > 0.12, "%s" % toy.state.speed[3])


func test_a_finger_between_them_pushes() -> void:
	var toy := _toy()
	toy.press(0, Vector2(0.0, 0.035))
	for i in 40:
		toy.move(0, Vector2(0.0, 0.035 - 0.0014 * i))
		toy.advance(FRAME)
		for one in toy.state.place:
			expect_true(one.distance_to(Vector2(0.0, 0.035 - 0.0014 * i)) > toy.spec.radius, "never under the finger")


func test_it_plays_by_itself_silently_on_the_home_page() -> void:
	var toy := _toy()
	for i in 600:
		toy.show_off(MotionReading.new(), FRAME)
	expect_true(toy.state.fastest() > 0.01)
	expect_eq(_sound.clicks.size() + _sound.knocks.size() + _bumps.all.size(), 0)
