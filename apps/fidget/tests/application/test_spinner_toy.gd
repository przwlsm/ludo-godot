extends TestSuite
## The toy as the player meets it: fingers and sensors in, motion, sound and
## bumps out.


class Sensor extends MotionSensor:
	var next := MotionReading.new()
	func read() -> MotionReading:
		return next


class Sound extends ToySound:
	var strikes := []
	var speed := 0.0
	var rub := 0.0
	var hush := 0.0
	func follow(to_speed: float, _load: float, to_rub: float, to_hush: float) -> void:
		speed = to_speed
		rub = to_rub
		hush = to_hush
	func strike(strength: float, _side := 0.0) -> void:
		strikes.append(strength)


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 60.0

var _sensor: Sensor
var _sound: Sound
var _bumps: Bumps


func _toy() -> SpinnerToy:
	_sensor = Sensor.new()
	_sound = Sound.new()
	_bumps = Bumps.new()
	return SpinnerToy.new(_sensor, _sound, _bumps)


func _flick(toy: SpinnerToy, speed: float, frames := 6, frame := FRAME) -> void:
	toy.press(0, Vector2(0.03, 0.0))
	for i in frames:
		toy.move(0, Vector2.from_angle((i + 1) * speed * frame) * 0.03)
		if i == frames - 1:
			toy.lift(0)
		toy.advance(frame)


func test_a_flick_spins_it_and_kicks_once() -> void:
	var toy := _toy()
	_flick(toy, 40.0)
	expect_true(toy.state.seen_spin > 30.0, "spins after a flick: %.1f" % toy.state.seen_spin)
	expect_true(not toy.is_held(), "the finger is gone")
	expect_eq(_bumps.all.size(), 2, "one touch, one kick")
	expect_true(_bumps.all[1] > _bumps.all[0], "the kick is the stronger one")


func test_a_flick_shorter_than_one_frame_still_counts() -> void:
	var toy := _toy()
	_flick(toy, 40.0, 1)
	expect_true(toy.state.seen_spin > 10.0, "moved by a one-frame flick: %.1f" % toy.state.seen_spin)


func test_a_flick_feels_the_same_at_any_frame_rate() -> void:
	var slow := _toy()
	_flick(slow, 40.0, 5, 1.0 / 45.0)
	var quick := _toy()
	_flick(quick, 40.0, 13, 1.0 / 120.0)
	expect_true(absf(slow.state.seen_spin - quick.state.seen_spin) < 8.0, "%.1f and %.1f" % [slow.state.seen_spin, quick.state.seen_spin])


func test_touching_beside_the_toy_does_nothing() -> void:
	var toy := _toy()
	expect_true(not toy.press(0, Vector2(0.06, 0.0)), "missed")
	expect_true(_bumps.all.is_empty() and _sound.strikes.is_empty(), "silent")


func test_a_grab_thuds_and_stops_it() -> void:
	var toy := _toy()
	toy.state.spin = 60.0
	toy.advance(FRAME)
	toy.press(0, Vector2(0.03, 0.0))
	expect_true(_bumps.all[-1] > 0.9, "a hard bump")
	toy.advance(FRAME)
	expect_true(_sound.rub > 0.3, "it rubs under the finger")
	for i in 40:
		toy.advance(FRAME)
	expect_true(absf(toy.state.seen_spin) < 0.01, "held still")


func test_ticks_come_when_slow_and_never_too_fast() -> void:
	var toy := _toy()
	toy.state.spin = 60.0
	for i in 60:
		toy.advance(FRAME)
	expect_true(_bumps.all.is_empty(), "no buzz at speed")
	toy.state.spin = 14.0
	for i in 60:
		toy.advance(FRAME)
	expect_true(_bumps.all.size() >= 4 and _bumps.all.size() <= 12, "%d ticks a second" % _bumps.all.size())


func test_a_shake_rattles() -> void:
	var toy := _toy()
	_sensor.next.jolt = 30.0
	for i in 60:
		toy.advance(FRAME)
	expect_true(_sound.strikes.size() > 3 and _sound.strikes.size() <= 13, "%d rattles" % _sound.strikes.size())


func test_a_hand_above_hushes_but_a_finger_passing_does_not() -> void:
	var toy := _toy()
	toy.state.spin = 60.0
	_sensor.next.near = true
	toy.advance(0.1)
	expect_eq(_sound.hush, 0.0)
	for i in 40:
		toy.advance(FRAME)
	expect_eq(_sound.hush, 1.0)
	toy.press(0, Vector2(0.0, 0.0))
	toy.advance(FRAME)
	expect_eq(_sound.hush, 0.0, "a finger on the toy is not a hand above it")


func test_a_thumb_left_on_the_sensor_does_not_keep_braking() -> void:
	var toy := _toy()
	_sensor.next.near = true
	for i in int(7.0 / FRAME):
		toy.advance(FRAME)
	toy.press(0, Vector2(0.0, 0.0))
	toy.advance(FRAME)
	toy.lift(0)
	toy.state.spin = 60.0
	for i in 60:
		toy.advance(FRAME)
	expect_eq(_sound.hush, 0.0, "a flick doesn't make it a hand again")
	expect_true(toy.state.spin > 55.0, "still spinning freely, %.1f" % toy.state.spin)
	_sensor.next.near = false
	toy.advance(FRAME)
	_sensor.next.near = true
	for i in 40:
		toy.advance(FRAME)
	expect_eq(_sound.hush, 1.0, "a real hand counts again")


func test_reflections_come_back_after_a_new_pose() -> void:
	var toy := _toy()
	toy.advance(FRAME)
	_sensor.next.gravity = Vector3(5.0, 5.0, 6.8)
	for i in 20:
		toy.advance(FRAME)
	expect_true(toy.lean.length() > 0.2, "the light slides")
	for i in 1800:
		toy.advance(FRAME)
	expect_true(toy.lean.length() < 0.03, "and settles")


func test_no_sensors_is_a_phone_lying_still() -> void:
	var toy := SpinnerToy.new(MotionSensor.new(), ToySound.new(), ToyHaptics.new())
	toy.state.spin = 20.0
	toy.advance(FRAME)
	expect_true(toy.state.seen_spin > 19.0 and toy.dark == 0.0, "plays on")
