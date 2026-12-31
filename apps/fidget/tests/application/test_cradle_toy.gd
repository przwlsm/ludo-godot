extends TestSuite
## The cradle as the player meets it.


class Sensor extends MotionSensor:
	var next := MotionReading.new()
	func read() -> MotionReading:
		return next


class Sound extends ToySound:
	var strikes := []  # [strength, side]
	func strike(strength: float, side := 0.0) -> void:
		strikes.append([strength, side])


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 60.0

var _sensor: Sensor
var _sound: Sound
var _bumps: Bumps


func _toy() -> CradleToy:
	_sensor = Sensor.new()
	_sound = Sound.new()
	_bumps = Bumps.new()
	return CradleToy.new(_sensor, _sound, _bumps)


func _run(toy: CradleToy, seconds: float) -> void:
	for i in int(seconds / FRAME):
		toy.advance(FRAME)


func _lift_and_let_go(toy: CradleToy, ball: int, angle: float) -> void:
	toy.press(0, toy.spec.ball_at(ball, 0.0))
	for i in 20:
		toy.move(0, toy.spec.ball_at(ball, angle * (i + 1) / 20.0))
		toy.advance(FRAME)
	_run(toy, 0.3)
	toy.lift(0)
	_sound.strikes.clear()
	_bumps.all.clear()


func test_lift_one_and_the_clicks_go_from_side_to_side() -> void:
	var toy := _toy()
	_lift_and_let_go(toy, 0, -0.5)
	_run(toy, 1.3)
	expect_true(_sound.strikes.size() >= 3 and _sound.strikes.size() <= 5, "%d clicks in 1.3 s" % _sound.strikes.size())
	expect_true(_sound.strikes[0][1] < -0.5 and _sound.strikes[1][1] > 0.5, "left, then right: %s" % [_sound.strikes])
	expect_eq(_bumps.all.size(), _sound.strikes.size(), "each click is felt too")


func test_a_higher_lift_clicks_harder() -> void:
	var heard := []
	for angle: float in [-0.15, -0.55]:
		var toy := _toy()
		_lift_and_let_go(toy, 0, angle)
		_run(toy, 0.4)
		heard.append(_sound.strikes[0][0])
	expect_true(heard[1] > heard[0] * 2.0, "%s" % [heard])


func test_a_click_is_heard_once_not_once_a_ball() -> void:
	var toy := _toy()
	_lift_and_let_go(toy, 0, -0.5)
	_run(toy, 0.25)
	expect_eq(_sound.strikes.size(), 1)


func test_two_fingers_hold_both_ends() -> void:
	var toy := _toy()
	toy.press(0, toy.spec.ball_at(0, 0.0))
	toy.press(1, toy.spec.ball_at(4, 0.0))
	toy.move(0, toy.spec.ball_at(0, -0.4))
	toy.move(1, toy.spec.ball_at(4, 0.4))
	_run(toy, 0.5)
	expect_true(toy.state.angle[0] < -0.38 and toy.state.angle[4] > 0.38, "%s" % toy.state.angle)
	toy.let_go()
	expect_false(toy.is_held())


func test_touching_beside_the_balls_does_nothing() -> void:
	var toy := _toy()
	expect_false(toy.press(0, Vector2(0.0, 0.05)))
	expect_true(_bumps.all.is_empty())


func test_holding_a_ball_never_vibrates() -> void:
	for held: Array in [[0, -0.5], [0, 0.25], [2, -0.3], [4, 0.5]]:
		var toy := _toy()
		toy.press(0, toy.spec.ball_at(held[0], 0.0))
		for i in 600:
			toy.move(0, toy.spec.ball_at(held[0], held[1] * minf(1.0, i / 40.0)))
			_sensor.next.push = Vector3(sin(i * 0.9), cos(i * 1.3), 0.0) * 1.5
			toy.advance(FRAME)
		expect_eq(_bumps.all.size(), 0, "holding %s" % [held])


func test_after_letting_go_there_is_one_tap_a_swing() -> void:
	var toy := _toy()
	_lift_and_let_go(toy, 0, -0.5)
	_run(toy, 4.0)
	expect_true(_bumps.all.size() >= 8 and _bumps.all.size() <= 12, "%d taps in 4 s" % _bumps.all.size())
	expect_true(_bumps.all.max() < 0.65, "never the heavy bump")


## Small steel cradles filmed by Maiti and Ghosh (arXiv 2111.08902) sway
## together for 40-120 s before they stop.
func test_it_stops_as_soon_as_a_real_one_even_in_a_hand() -> void:
	var toy := _toy()
	toy.dress(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/cradle.json")), "steel")
	toy.state.angle[0] = -0.55
	for i in 60 * 100:
		var time := i * FRAME
		if i == 60 * 40:
			expect_true(toy.state.liveliest() > 0.05, "still swaying after 40 s")
		_sensor.next.gravity = Vector3(0.05 * sin(time * 1.9) + 0.04 * sin(time * 7.7), 6.9, 6.9)
		_sensor.next.push = Vector3(sin(i * 0.9), cos(i * 1.3), 0.0) * 0.3
		toy.advance(FRAME)
	expect_true(toy.is_resting() and toy._highest() < 0.004, "moving at %.3f after 100 s" % toy.state.liveliest())


func test_lying_back_does_not_magnify_a_lean() -> void:
	var toy := _toy()
	_sensor.next.gravity = Vector3(-1.7, 3.4, 9.0)  # 10 degrees aside, nearly flat
	_run(toy, 8.0)
	for i in 5:
		expect_true(toy.state.angle[i] > 0.0 and toy.state.angle[i] < 0.25, "%.2f" % toy.state.angle[i])


func test_the_balls_hang_towards_the_real_ground() -> void:
	for case: Array in [[Vector3(0.0, 9.81, 0.0), 0.0], [Vector3(-3.0, 9.3, 0.0), 0.31], [Vector3(0.0, 0.0, 9.81), 0.0], [Vector3(0.0, -9.81, 0.0), INF]]:
		var toy := _toy()
		_sensor.next.gravity = case[0]
		_sensor.next.near = true  # a hand above calms it sooner
		_run(toy, 12.0)
		if case[1] == INF:
			expect_true(absf(toy.state.angle[2]) <= toy.spec.farthest, "upside down stays inside the frame")
		else:
			expect_true(absf(toy.state.angle[2] - case[1]) < 0.03, "%s hangs at %.2f" % [case[0], toy.state.angle[2]])


func test_the_home_page_keeps_it_swinging_in_silence() -> void:
	var toy := _toy()
	for i in 60 * 40:
		toy.show_off(MotionReading.new(), FRAME)
	expect_true(toy.state.liveliest() > 0.05 or toy._highest() > 0.05, "still moving")
	expect_true(_sound.strikes.is_empty())
	var other := _toy()
	other.take_over(toy)
	expect_eq(other.state.angle, toy.state.angle)
