extends TestSuite
## The gyro ball as the player meets it.


class Sound extends ToySound:
	var clanks := 0
	var notes := PackedFloat32Array()
	func clank_at(_metal: int, _strength: float, _side: float, _later: float, _pitch: float) -> void:
		clanks += 1
	func tones(values: PackedFloat32Array) -> void:
		notes = values


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


class Hand extends MotionSensor:
	var now := MotionReading.new()
	func read() -> MotionReading:
		return now


const FRAME := 1.0 / 90.0

var _sound: Sound
var _bumps: Bumps
var _hand: Hand


func _toy() -> GyroballToy:
	_sound = Sound.new()
	_bumps = Bumps.new()
	_hand = Hand.new()
	var toy := GyroballToy.new(_hand, _sound, _bumps)
	toy.dress(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/gyroball.json")), "blue")
	return toy


## A hand that tilts the phone round and round, so many times a second.
func _circle(toy: GyroballToy, times: float, seconds: float, strength := 3.0) -> void:
	for i in roundi(seconds / FRAME):
		var way := Vector2.from_angle(TAU * times * i * FRAME) * strength * FRAME
		_hand.now.turn = Vector3(way.x, way.y, 0.0)
		toy.advance(FRAME)
	_hand.now.turn = Vector3.ZERO


func test_circling_the_wrist_makes_it_fast_and_bright() -> void:
	var toy := _toy()
	toy.greet()
	toy.advance(FRAME)
	var before := toy.state.spin
	_circle(toy, 2.5, 6.0)
	expect_true(toy.state.spin > before * 2.0, "%f" % toy.state.spin)
	expect_true(toy.glow > 0.7, "it glows: %f" % toy.glow)
	expect_true(_sound.notes.size() > 0)


func test_shaking_to_and_fro_or_a_still_hand_does_not() -> void:
	var toy := _toy()
	toy.greet()
	for i in 270:
		_hand.now.turn = Vector3(sin(i * FRAME * TAU * 3.0) * 4.0 * FRAME, 0.0, 0.0)
		toy.advance(FRAME)
	expect_true(toy.state.spin < 260.0, "%f" % toy.state.spin)


func test_swinging_it_round_without_tilting_works_too() -> void:
	var toy := _toy()
	toy.greet()
	for i in 450:
		var way := Vector2.from_angle(TAU * 2.5 * i * FRAME) * 6.0
		_hand.now.push = Vector3(way.x, way.y, 0.0)
		toy.advance(FRAME)
	expect_true(toy.state.spin > 350.0, "%f" % toy.state.spin)


func test_a_swipe_starts_it_and_a_resting_finger_stops_it() -> void:
	var toy := _toy()
	expect_true(toy.press(0, Vector2(-0.02, 0.0)))
	for i in 9:
		toy.move(0, Vector2(-0.02 + 0.005 * i, 0.0))
		toy.advance(FRAME)
	toy.lift(0)
	expect_true(toy.state.spin > 90.0, "%f" % toy.state.spin)
	toy.press(0, Vector2(0.0, 0.005))
	for i in 90:
		toy.advance(FRAME)
	expect_eq(toy.state.spin, 0.0)


func test_a_finger_going_round_works_like_the_wrist() -> void:
	var toy := _toy()
	toy.greet()
	toy.press(0, Vector2(0.025, 0.0))
	for i in 360:
		toy.move(0, Vector2.from_angle(TAU * 2.0 * i * FRAME) * 0.025)
		toy.advance(FRAME)
	expect_true(toy.state.spin > 380.0, "%f" % toy.state.spin)


func test_only_new_lamps_are_felt() -> void:
	var toy := _toy()
	toy.press(0, Vector2(0.02, 0.0))
	toy.lift(0)
	_circle(toy, 3.0, 12.0)
	var bumps := _bumps.all.size()
	expect_true(bumps >= 5 and bumps <= 8, "%d taps" % bumps)
	_circle(toy, 3.0, 3.0)
	expect_eq(_bumps.all.size(), bumps, "none while it keeps its speed")


func test_it_says_what_to_do() -> void:
	var toy := _toy()
	for i in 120:
		toy.advance(FRAME)
	expect_eq(toy.advice(), "Swipe the ball to start it")
	toy.greet()
	for i in 20:
		toy.advance(FRAME)
	expect_eq(toy.advice(), "Now circle your wrist")
	_circle(toy, 3.0, 8.0)
	expect_eq(toy.advice(), "")
