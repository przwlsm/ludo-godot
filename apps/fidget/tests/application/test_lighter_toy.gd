extends TestSuite
## The flip lighter as the player meets it.


class Sensor extends MotionSensor:
	var next := MotionReading.new()
	func read() -> MotionReading:
		return next


class Sound extends ToySound:
	var clanks := []
	var metals := {}
	func clank(metal: int, strength: float, _side := 0.0) -> void:
		clanks.append([metal, strength])
	func set_metal(metal: int, values: PackedFloat32Array) -> void:
		metals[metal] = values


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 90.0

var _sensor: Sensor
var _sound: Sound
var _bumps: Bumps


func _toy() -> LighterToy:
	_sensor = Sensor.new()
	_sound = Sound.new()
	_bumps = Bumps.new()
	_sensor.next.gravity = Vector3(0.0, 9.0, 4.0)
	var toy := LighterToy.new(_sensor, _sound, _bumps)
	toy.dress(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/lighter.json")), "chrome")
	return toy


func _run(toy: LighterToy, seconds: float) -> void:
	for i in roundi(seconds / FRAME):
		toy.advance(FRAME)


## Taps a place on the lighter itself.
func _tap(toy: LighterToy, spot: Vector2) -> bool:
	var hit := toy.press(0, spot - toy.looks_at)
	_run(toy, 0.05)
	toy.lift(0)
	return hit


func _heard(metal: int) -> int:
	return _sound.clanks.filter(func(one: Array) -> bool: return one[0] == metal).size()


func test_tap_opens_wheel_lights_tap_shuts() -> void:
	var toy := _toy()
	expect_true(_tap(toy, Vector2(0.0, 0.010)))
	_run(toy, 1.0)
	expect_true(toy.state.angle > 2.9)
	expect_true(_heard(LighterToy.Metal.OPEN) >= 1)
	_tap(toy, LighterSpec.WHEEL)
	_run(toy, 0.6)
	expect_true(toy.state.lit and toy.state.flame > 0.9)
	expect_true(_heard(LighterToy.Metal.STRIKE) >= 1)
	_tap(toy, LighterSpec.HINGE + Vector2(0.018, 0.010).rotated(toy.state.angle))
	_run(toy, 0.6)
	expect_true(toy.state.angle == 0.0 and not toy.state.lit)
	expect_true(_heard(LighterToy.Metal.SHUT) >= 1)
	_run(toy, 4.0)
	expect_true(toy.is_resting())


func test_a_finger_turns_the_lid_all_the_way() -> void:
	var toy := _toy()
	var arm := Vector2(0.034, 0.012)
	toy.press(0, LighterSpec.HINGE + arm - toy.looks_at)
	for i in 60:
		toy.move(0, LighterSpec.HINGE + arm.rotated(LighterSpec.OPENS_TO * i / 59.0) - toy.looks_at)
		toy.advance(FRAME)
	toy.lift(0)
	_run(toy, 0.4)
	expect_true(toy.state.angle > 2.9, "%.2f" % toy.state.angle)
	expect_eq(_heard(LighterToy.Metal.SLIP), 1)


func test_a_thumb_rolling_down_lights_it() -> void:
	var toy := _toy()
	_tap(toy, Vector2(0.0, -0.01))
	_run(toy, 1.0)
	toy.press(0, LighterSpec.WHEEL + Vector2(0.0, 0.004) - toy.looks_at)
	for i in 10:
		toy.move(0, LighterSpec.WHEEL + Vector2(0.0, 0.004 - 0.0016 * i) - toy.looks_at)
		toy.advance(FRAME)
	toy.lift(0)
	expect_true(toy.state.lit)


func test_a_flick_of_the_wrist_opens_it_once() -> void:
	var toy := _toy()
	_sensor.next.turn = Vector3(0.0, 0.0, 14.0 * FRAME)
	_run(toy, 0.1)
	_sensor.next.turn = Vector3.ZERO
	_run(toy, 0.5)
	expect_true(toy.state.angle > 2.9)
	_sensor.next.turn = Vector3(0.0, 0.0, 3.0 * FRAME)
	_run(toy, 1.0)
	expect_true(toy.state.angle > 2.9, "turning it slowly does nothing")


func test_the_flame_stands_up_however_the_phone_is_held() -> void:
	var toy := _toy()
	_run(toy, 1.0)
	expect_true(absf(toy.flame_lean.x) < 0.05)
	_sensor.next.gravity = Vector3(5.0, 8.0, 2.0)
	_run(toy, 1.0)
	expect_true(toy.flame_lean.x > 0.4)
	_sensor.next.gravity = Vector3(0.0, 0.0, 9.81)
	_run(toy, 1.0)
	expect_true(toy.flame_lean.length() < 0.05, "lying on a table it is drawn upright")


func test_it_tells_what_to_do_and_never_buzzes_while_waiting() -> void:
	var toy := _toy()
	_tap(toy, Vector2(0.0, -0.01))
	_run(toy, 5.0)
	expect_true(toy.advice() != "")
	var bumps := _bumps.all.size()
	expect_true(bumps >= 1 and bumps <= 2, "%d bumps" % bumps)
	_run(toy, 3.0)
	expect_eq(_bumps.all.size(), bumps)


func test_its_greeting_is_heard_and_not_felt() -> void:
	var toy := _toy()
	toy.greet()
	_run(toy, 1.5)
	expect_true(_heard(LighterToy.Metal.SHUT) >= 1 and _bumps.all.is_empty())
	expect_true(toy.state.angle == 0.0 and toy.is_resting())


func test_left_alone_it_burns_down() -> void:
	var toy := _toy()
	toy.state.angle = LighterSpec.OPENS_TO
	toy.state.lit = true
	_run(toy, 10.0)
	expect_true(toy.state.lit)
	_run(toy, 145.0)
	expect_false(toy.state.lit)


func test_the_metals_are_33_safe_numbers() -> void:
	_toy()
	expect_eq(_sound.metals.size(), 4)
	for values: PackedFloat32Array in _sound.metals.values() + [MetalSound.from_dict({"notes": [[NAN, "x", INF], 4], "noise": "loud"}, 1.0)]:
		expect_eq(values.size(), 33)
		for one in values:
			expect_true(is_finite(one) and one >= 0.0)
