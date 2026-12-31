extends TestSuite
## The sand tray as the player meets it.


class Sensor extends MotionSensor:
	var next := MotionReading.new()
	func read() -> MotionReading:
		return next


class Sound extends ToySound:
	var loudest := 0.0
	var now := 0.0
	func follow(speed: float, _load: float, _rub: float, _hush: float) -> void:
		now = speed
		loudest = maxf(loudest, speed)


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 90.0

var _sensor: Sensor
var _sound: Sound
var _bumps: Bumps


func _toy() -> SandToy:
	_sensor = Sensor.new()
	_sound = Sound.new()
	_bumps = Bumps.new()
	var toy := SandToy.new(_sensor, _sound, _bumps)
	toy.dress(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/sand.json")), "white")
	return toy


func _draw(toy: SandToy, by: Vector2, seconds: float) -> void:
	toy.press(0, -by * 0.5)
	var frames := roundi(seconds / FRAME)
	for i in frames:
		toy.move(0, by * ((i + 1.0) / frames - 0.5))
		toy.advance(FRAME)


func test_a_line_has_no_gaps() -> void:
	var toy := _toy()
	toy.press(0, Vector2(-0.02, 0.0))
	var last := Vector2(-0.02, 0.0)
	for i in 20:
		toy.move(0, Vector2(-0.02 + 0.002 * (i + 1), 0.01 * sin(i)))
		toy.advance(FRAME)
		expect_eq(toy.strokes.size(), 1)
		expect_true(toy.strokes[0].from.is_equal_approx(last), "goes on where it was")
		expect_eq(toy.strokes[0].starts, i == 0)
		last = toy.strokes[0].to


func test_the_finger_sinks_in() -> void:
	var toy := _toy()
	toy.press(0, Vector2.ZERO)
	toy.advance(FRAME)
	var first := toy.strokes[0].tool.y
	for i in 15:
		toy.advance(FRAME)
	expect_true(first < toy.spec.finger.y * 0.5 and is_equal_approx(toy.strokes[0].tool.y, toy.spec.finger.y))


func test_faster_is_louder_and_still_is_silent() -> void:
	var slow := _toy()
	_draw(slow, Vector2(0.02, 0.0), 0.5)
	var quiet := _sound.loudest
	var fast := _toy()
	_draw(fast, Vector2(0.05, 0.0), 0.15)
	expect_true(_sound.loudest > quiet * 2.0, "%.1f and %.1f" % [quiet, _sound.loudest])
	for i in 60:
		fast.advance(FRAME)
	expect_true(_sound.now < 0.1, "%.2f" % _sound.now)
	expect_eq(_bumps.all.size(), 0, "sand never buzzes")


func test_two_fingers_are_a_rake() -> void:
	var toy := _toy()
	toy.press(0, Vector2(-0.014, 0.02))
	toy.press(1, Vector2(0.014, 0.02))
	toy.advance(FRAME)
	var teeth := roundi(0.028 / toy.spec.tooth_gap) + 1
	expect_eq(toy.strokes.size(), teeth)
	toy.move(0, Vector2(-0.014, 0.01))
	toy.move(1, Vector2(0.014, 0.01))
	toy.advance(FRAME)
	expect_true(toy.strokes.size() == teeth and not toy.strokes[3].starts)
	toy.lift(1)
	toy.advance(FRAME)
	expect_eq(toy.strokes.size(), 1, "one finger again")


func test_ten_fingers_are_not_too_many() -> void:
	var toy := _toy()
	for i in 14:
		toy.press(i, Vector2(-0.02 + i * 0.003, 0.0))
	toy.advance(FRAME)
	expect_true(toy.strokes.size() <= SandToy.MOST_STROKES)


func test_shaking_loosens_the_sand_and_a_quiet_hand_does_not() -> void:
	var toy := _toy()
	_sensor.next.push = Vector3(1.5, 1.0, 0.5)
	toy.advance(FRAME)
	expect_eq(toy.loose, 0.0)
	_sensor.next.push = Vector3(15.0, 9.0, 0.0)
	toy.advance(FRAME)
	expect_true(toy.loose > 0.8)
	_sensor.next.push = Vector3.ZERO
	for i in 90:
		toy.advance(FRAME)
	expect_eq(toy.loose, 0.0)
	expect_true(toy.is_resting())


func test_a_finger_outside_stays_in_the_tray() -> void:
	var toy := _toy()
	expect_false(toy.press(0, Vector2(0.05, 0.0)))
	toy.press(0, Vector2.ZERO)
	toy.move(0, Vector2(1.0, 1.0))
	toy.advance(FRAME)
	expect_true(toy.strokes[0].to.x < toy.spec.half.x and toy.strokes[0].to.y < toy.spec.half.y)


func test_it_says_what_else_it_can_do() -> void:
	var toy := _toy()
	expect_eq(toy.advice(), "")
	for i in 10:
		_draw(toy, Vector2(0.045, 0.0), 0.2)
		toy.lift(0)
	expect_eq(toy.advice(), "Two fingers make a rake")
	for i in 25:
		_draw(toy, Vector2(0.045, 0.0), 0.2)
		toy.lift(0)
	expect_eq(toy.advice(), "Shake to smooth the sand")
