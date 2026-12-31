extends TestSuite
## The bubble sheet as the player meets it.


class Sensor extends MotionSensor:
	var next := MotionReading.new()
	func read() -> MotionReading:
		return next


class Sound extends ToySound:
	var pops := []  # [strength, side, note]
	func pop(strength: float, side: float, note: float, _ring: float) -> void:
		pops.append([strength, side, note])


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 60.0

var _sensor: Sensor
var _sound: Sound
var _bumps: Bumps


func _toy() -> BubbleToy:
	_sensor = Sensor.new()
	_sound = Sound.new()
	_bumps = Bumps.new()
	return BubbleToy.new(_sensor, _sound, _bumps)


func _run(toy: BubbleToy, seconds: float) -> void:
	for i in int(seconds / FRAME):
		toy.advance(FRAME)


func _press_all(toy: BubbleToy) -> void:
	for i in BubbleSpec.COUNT:
		toy.press(0, toy.spec.middle(i))
		_run(toy, 0.1)
		toy.lift(0)
	_run(toy, 0.3)


func _swipe(toy: BubbleToy, from: Vector2, far: float) -> void:
	toy.press(0, from)
	for i in 10:
		toy.move(0, from + Vector2(far * (i + 1) / 10.0, 0.0))
		toy.advance(FRAME)
	toy.lift(0)
	_run(toy, 1.2)


func test_a_press_pops_once_and_is_felt_once() -> void:
	var toy := _toy()
	toy.press(0, toy.spec.middle(0))
	_run(toy, 0.5)
	toy.lift(0)
	_run(toy, 0.5)
	expect_true(toy.state.is_down(0), "it stays down")
	expect_eq(toy.state.count_down(), 1, "only that one")
	expect_eq(_sound.pops.size(), 1)
	expect_eq(_bumps.all.size(), 1)
	expect_true(_sound.pops[0][1] < -0.5, "heard on the left")
	expect_true(toy.is_resting())


func test_the_quickest_tap_still_pops() -> void:
	for i: int in [0, 9, 23]:
		var toy := _toy()
		toy.press(0, toy.spec.middle(i) + Vector2(0.0, 0.0058))
		toy.lift(0)
		_run(toy, 0.3)
		expect_true(toy.state.is_down(i), "bubble %d" % i)


func test_one_fast_glide_pops_the_whole_row() -> void:
	var toy := _toy()
	toy.press(0, toy.spec.middle(4))
	toy.advance(FRAME)
	toy.move(0, toy.spec.middle(7))
	toy.advance(FRAME)
	toy.lift(0)
	_run(toy, 0.3)
	expect_eq(toy.state.count_down(), 4)
	expect_eq(_sound.pops.size(), 4)


func test_neighbours_have_their_own_notes() -> void:
	var toy := _toy()
	_press_all(toy)
	expect_eq(_sound.pops.size(), BubbleSpec.COUNT)
	for i in BubbleSpec.COUNT - 1:
		expect_true(absf(_sound.pops[i][2] - _sound.pops[i + 1][2]) > 1.0, "%d and the next" % i)


func test_all_down_then_a_swipe_brings_them_up() -> void:
	var toy := _toy()
	expect_eq(toy.advice(), "")
	_press_all(toy)
	expect_true(toy.advice() != "", "it says what to do")
	_swipe(toy, Vector2(-0.01, 0.0), 0.03)
	expect_eq(toy.state.count_down(), 0)
	expect_eq(toy.state.turn, 0.0)
	expect_true(toy.is_resting())


func test_an_ordinary_swipe_is_enough_either_way() -> void:
	for way: float in [-1.0, 1.0]:
		var toy := _toy()
		_press_all(toy)
		var from := Vector2(-0.012 * way, 0.0)
		toy.press(0, from)
		for i in 18:  # 2.4 cm in 0.3 s, as measured on the phone
			toy.move(0, from + Vector2(0.024 * way * (i + 1) / 18.0, 0.0))
			toy.advance(FRAME)
		toy.lift(0)
		_run(toy, 1.2)
		expect_eq(toy.state.count_down(), 0, "swipe %d" % int(way))


func test_a_glide_over_the_last_bubble_does_not_turn_the_sheet() -> void:
	var toy := _toy()
	_press_all(toy)
	toy.state.side[4] = 0
	toy.state.depth[4] = 0.0
	_swipe(toy, toy.spec.middle(4), 0.045)
	expect_eq(toy.state.count_down(), BubbleSpec.COUNT)


func test_a_swipe_from_beside_turns_it_at_any_time() -> void:
	var toy := _toy()
	toy.press(0, toy.spec.middle(0))
	_run(toy, 0.2)
	toy.lift(0)
	_swipe(toy, Vector2(-toy.spec.half().x - 0.004, 0.0), 0.04)
	expect_eq(toy.state.count_down(), BubbleSpec.COUNT - 1)
	expect_false(toy.state.is_down(3), "it is on the other side now")


func test_a_small_swipe_falls_back() -> void:
	var toy := _toy()
	var from := Vector2(-toy.spec.half().x - 0.004, 0.0)
	toy.press(0, from)
	toy.move(0, from + Vector2(0.007, 0.0))
	toy.move(0, from + Vector2(0.012, 0.0))
	_run(toy, 0.5)
	toy.lift(0)
	_run(toy, 1.0)
	expect_eq(toy.state.count_down(), 0)
	expect_true(toy.is_resting())


func test_turning_the_phone_over_and_back_turns_the_sheet() -> void:
	for held: float in [1.0, 20.0]:
		var toy := _toy()
		_sensor.next.gravity = Vector3(0.0, 0.0, -9.8)
		_run(toy, held)
		_sensor.next.gravity = Vector3(0.0, 5.0, 8.0)
		_run(toy, 1.5)
		var down := BubbleSpec.COUNT if held < 4.0 else 0
		expect_eq(toy.state.count_down(), down, "face down for %d s" % int(held))


func test_nothing_buzzes_while_pressing_or_turning() -> void:
	var toy := _toy()
	_press_all(toy)
	_bumps.all.clear()
	toy.press(0, toy.spec.middle(5))
	_run(toy, 3.0)
	toy.lift(0)
	expect_eq(_bumps.all.size(), 0, "a finger resting on a bubble")


func test_it_plays_by_itself_silently_on_the_home_page() -> void:
	var toy := _toy()
	var most := 0
	for i in int(12.0 / FRAME):
		toy.show_off(MotionReading.new(), FRAME)
		most = maxi(most, toy.state.count_down())
	expect_true(most > 6, "%d down" % most)
	expect_eq(_sound.pops.size() + _bumps.all.size(), 0)
