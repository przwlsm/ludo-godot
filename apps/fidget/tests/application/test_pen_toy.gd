extends TestSuite
## The click pen as the player meets it.


class Sensor extends MotionSensor:
	var next := MotionReading.new()
	func read() -> MotionReading:
		return next


class Sound extends ToySound:
	var strikes := []
	func strike(strength: float, _side := 0.0) -> void:
		strikes.append(strength)


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 90.0

var _sound: Sound
var _bumps: Bumps


func _toy(material := "clear") -> PenToy:
	_sound = Sound.new()
	_bumps = Bumps.new()
	var toy := PenToy.new(Sensor.new(), _sound, _bumps)
	toy.dress(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/pen.json")), material)
	return toy


func _run(toy: PenToy, seconds: float) -> void:
	for i in roundi(seconds / FRAME):
		toy.advance(FRAME)


func test_press_clicks_and_letting_go_clicks_again() -> void:
	for material: String in PenSpec.MATERIALS:
		var toy := _toy(material)
		toy.press(0, Vector2(0.0, 0.05))
		_run(toy, 0.3)
		expect_true(_sound.strikes.size() == 1 and _bumps.all.size() == 1, "%s down: %d heard, %d felt" % [material, _sound.strikes.size(), _bumps.all.size()])
		_run(toy, 2.0)
		expect_eq(_bumps.all.size(), 1, "holding it is still")
		toy.lift(0)
		_run(toy, 0.4)
		expect_true(_sound.strikes.size() >= 2 and _sound.strikes.size() <= 4, "%s up: %d" % [material, _sound.strikes.size()])
		expect_eq(_bumps.all.size(), 2, material)
		expect_true(toy.state.writing and toy.is_resting(), material)


func test_the_quickest_tap_still_clicks() -> void:
	for material: String in PenSpec.MATERIALS:
		var toy := _toy(material)
		for i in 6:
			toy.press(0, Vector2(0.0, 0.05))
			toy.lift(0)
			_run(toy, 0.16)
			expect_eq(toy.state.writing, i % 2 == 0, "%s tap %d" % [material, i])


func test_only_the_upper_part_is_the_button() -> void:
	var toy := _toy()
	expect_false(toy.press(0, Vector2(0.0, -0.04)))
	expect_false(toy.press(0, Vector2(0.03, 0.05)))
	expect_true(toy.press(0, Vector2(0.008, 0.04)))


func test_it_plays_by_itself_silently_on_the_home_page() -> void:
	var toy := _toy()
	var changes := 0
	var before := false
	for i in 720:
		toy.show_off(MotionReading.new(), FRAME)
		if toy.state.writing != before:
			before = toy.state.writing
			changes += 1
	expect_true(changes >= 4, "%d" % changes)
	expect_eq(_sound.strikes.size() + _bumps.all.size(), 0)


func test_its_first_click_is_heard_but_not_felt() -> void:
	var toy := _toy()
	toy.greet()
	_run(toy, 0.6)
	expect_true(_sound.strikes.size() >= 2 and toy.state.writing)
	expect_eq(_bumps.all.size(), 0)
	toy.press(0, Vector2(0.0, 0.05))
	_run(toy, 0.2)
	expect_eq(_bumps.all.size(), 1)
