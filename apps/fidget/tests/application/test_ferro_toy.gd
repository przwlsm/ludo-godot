extends TestSuite
## The magnetic liquid as the player meets it.


class Sensor extends MotionSensor:
	var next := MotionReading.new()
	func read() -> MotionReading:
		return next


class Sound extends ToySound:
	var pops := []
	func pop(strength: float, _side: float, _note: float, _ring: float) -> void:
		pops.append(strength)


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 90.0

var _sound: Sound
var _bumps: Bumps


func _toy() -> FerroToy:
	_sound = Sound.new()
	_bumps = Bumps.new()
	var sensor := Sensor.new()
	sensor.next.gravity = Vector3(0.0, 0.0, -9.8)
	var toy := FerroToy.new(sensor, _sound, _bumps)
	toy.dress(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/ferro.json")), "black")
	return toy


func _run(toy: FerroToy, seconds: float) -> void:
	for i in roundi(seconds / FRAME):
		toy.advance(FRAME)


func test_a_finger_raises_spikes_and_they_melt_when_it_goes() -> void:
	var toy := _toy()
	expect_true(toy.press(0, Vector2.ZERO))
	_run(toy, 0.8)
	expect_true(_sound.pops.size() >= 3 and _sound.pops.max() < 0.3, "%d soft sounds" % _sound.pops.size())
	expect_eq(_bumps.all.size(), 1, "one light tap as they stand up")
	_run(toy, 3.0)
	expect_eq(_bumps.all.size(), 1, "holding it is still")
	toy.lift(0)
	_run(toy, 3.0)
	expect_true(Array(toy.state.tall).max() < 0.05)
	expect_eq(_bumps.all.size(), 1)
	expect_true(toy.is_resting(), "%.4f m/s" % toy.state.fastest())


func test_two_fingers_share_the_liquid() -> void:
	var toy := _toy()
	toy.press(0, Vector2(-0.006, 0.0))
	toy.press(1, Vector2(0.006, 0.0))
	_run(toy, 0.4)
	for i in 60:
		toy.move(0, Vector2(-0.006 - i * 0.00015, i * 0.0003))
		toy.move(1, Vector2(0.006 + i * 0.00015, -i * 0.0003))
		toy.advance(FRAME)
	_run(toy, 0.8)
	var left := Array(toy.state.place).filter(func(one: Vector2) -> bool: return one.y > 0.0).size()
	expect_true(left > 8 and left < 28, "%d of 36 went with one finger" % left)


func test_a_touch_outside_misses() -> void:
	expect_false(_toy().press(0, Vector2(0.05, 0.0)))


func test_it_plays_by_itself_silently_on_the_home_page() -> void:
	var toy := _toy()
	var most := 0.0
	for i in 1100:
		toy.show_off(MotionReading.new(), FRAME)
		most = maxf(most, Array(toy.state.tall).max())
	expect_true(most > 0.5)
	expect_eq(_sound.pops.size() + _bumps.all.size(), 0)
