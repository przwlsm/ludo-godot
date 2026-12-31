extends TestSuite
## The switches as the player meets them.


class Sound extends ToySound:
	var clanks := []
	func clank_at(metal: int, strength: float, _side: float, _later: float, _pitch: float) -> void:
		clanks.append([metal, strength])


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 90.0

var _sound: Sound
var _bumps: Bumps


func _toy() -> SwitchesToy:
	_sound = Sound.new()
	_bumps = Bumps.new()
	var toy := SwitchesToy.new(MotionSensor.new(), _sound, _bumps)
	toy.dress(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/switches.json")), "steel")
	return toy


func _run(toy: SwitchesToy, frames: int) -> void:
	for i in frames:
		toy.advance(FRAME)


func _where(part: SwitchesSpec.Part) -> Vector2:
	return SwitchesToy.seen_at(SwitchesToy.PLACES[part], SwitchesToy.AIMS[part].z) - SwitchesToy.LOOKS_AT


func _tap(toy: SwitchesToy, at: Vector2) -> void:
	expect_true(toy.press(0, at))
	_run(toy, 4)
	toy.lift(0)
	_run(toy, 40)


func test_a_tap_works_every_switch_with_a_click_and_one_tap_felt() -> void:
	for part: int in [SwitchesSpec.Part.TOGGLE, SwitchesSpec.Part.BUTTON]:
		var toy := _toy()
		_tap(toy, _where(part))
		expect_true(toy.state.is_on(part), SwitchesSpec.NAMES[part])
		expect_true(_sound.clanks.size() >= 2)
		expect_eq(_bumps.all.size(), 1, SwitchesSpec.NAMES[part])
	var turning := _toy()
	_tap(turning, _where(SwitchesSpec.Part.ROTARY))
	expect_eq(turning.state.snaps[SwitchesSpec.Part.ROTARY].turns, 1)


func test_the_rocker_wants_its_raised_end() -> void:
	var toy := _toy()
	var middle := _where(SwitchesSpec.Part.ROCKER)
	_tap(toy, middle - Vector2(0.007, 0.0))
	expect_false(toy.state.is_on(SwitchesSpec.Part.ROCKER))
	expect_eq(_bumps.all.size(), 0)
	_tap(toy, middle + Vector2(0.007, 0.0))
	expect_true(toy.state.is_on(SwitchesSpec.Part.ROCKER))
	_tap(toy, middle - Vector2(0.007, 0.0))
	expect_false(toy.state.is_on(SwitchesSpec.Part.ROCKER))


func test_the_lever_waits_under_its_cover() -> void:
	var toy := _toy()
	_tap(toy, _where(SwitchesSpec.Part.LEVER))
	expect_true(toy.state.is_on(SwitchesSpec.Part.COVER), "the cover opens first")
	expect_false(toy.state.is_on(SwitchesSpec.Part.LEVER))
	_tap(toy, _where(SwitchesSpec.Part.LEVER))
	expect_true(toy.state.is_on(SwitchesSpec.Part.LEVER))
	_tap(toy, _where(SwitchesSpec.Part.COVER))
	expect_false(toy.state.is_on(SwitchesSpec.Part.LEVER))
	expect_false(toy.state.is_on(SwitchesSpec.Part.COVER))


func test_a_finger_leads_a_lever_there_and_back() -> void:
	var toy := _toy()
	var at := _where(SwitchesSpec.Part.TOGGLE)
	toy.press(0, at)
	for i in 10:
		toy.move(0, at + Vector2(0.0, 0.0004 * i))
		toy.advance(FRAME)
	expect_false(toy.state.is_on(SwitchesSpec.Part.TOGGLE))
	expect_true(toy.state.snaps[0].at > -0.5, "it leans with the finger")
	for i in 10:
		toy.move(0, at + Vector2(0.0, 0.0036 + 0.0004 * i))
		toy.advance(FRAME)
	expect_true(toy.state.is_on(SwitchesSpec.Part.TOGGLE))
	for i in 20:
		toy.move(0, at + Vector2(0.0, 0.0072 - 0.0005 * i))
		toy.advance(FRAME)
	expect_false(toy.state.is_on(SwitchesSpec.Part.TOGGLE))
	toy.lift(0)
	_run(toy, 20)
	expect_true(toy.is_resting())


func test_a_whole_turn_of_the_knob_is_four_jumps() -> void:
	var toy := _toy()
	var middle := _where(SwitchesSpec.Part.ROTARY)
	toy.press(0, middle + Vector2(0.012, 0.0))
	for i in 121:
		toy.move(0, middle + Vector2.from_angle(-TAU * i / 120.0) * 0.012)
		toy.advance(FRAME)
	expect_eq(toy.state.snaps[SwitchesSpec.Part.ROTARY].turns, 4)
	expect_eq(_bumps.all.size(), 4)
	toy.lift(0)
	for i in 60:
		toy.press(0, middle + Vector2.from_angle(TAU * i / 120.0) * 0.012) if i == 0 else toy.move(0, middle + Vector2.from_angle(TAU * i / 120.0) * 0.012)
		toy.advance(FRAME)
	expect_eq(toy.state.snaps[SwitchesSpec.Part.ROTARY].turns, 4, "never backwards")


func test_two_fingers_work_two_switches_and_holding_is_quiet() -> void:
	var toy := _toy()
	toy.press(0, _where(SwitchesSpec.Part.BUTTON))
	toy.press(1, _where(SwitchesSpec.Part.KEY))
	_run(toy, 30)
	expect_eq(toy.state.key.deep, SwitchesSpec.KEY_DEEP)
	expect_eq(toy.state.button.deep, SwitchesSpec.BUTTON_DEEP)
	var bumps := _bumps.all.size()
	var clanks := _sound.clanks.size()
	_run(toy, 90)
	expect_eq(_bumps.all.size(), bumps)
	expect_eq(_sound.clanks.size(), clanks)


func test_its_own_flip_is_heard_not_felt() -> void:
	var toy := _toy()
	toy.greet()
	expect_false(toy.is_resting())
	_run(toy, 70)
	expect_true(_sound.clanks.size() > 0)
	expect_eq(_bumps.all.size(), 0)
