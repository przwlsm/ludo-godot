extends TestSuite
## The music box as the player meets it.


class Sound extends ToySound:
	var plucks := []
	var clanks := 0
	func pluck(tooth: int, _hertz: float, _fade: float, _strength: float, _side: float, _later: float) -> void:
		plucks.append(tooth)
	func clank(_metal: int, _strength: float, _side := 0.0) -> void:
		clanks += 1


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 90.0

var _sound: Sound
var _bumps: Bumps


func _toy() -> MusicboxToy:
	_sound = Sound.new()
	_bumps = Bumps.new()
	var toy := MusicboxToy.new(MotionSensor.new(), _sound, _bumps)
	toy.dress(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/musicbox.json")), "lullaby")
	return toy


func _wind(toy: MusicboxToy, way: float) -> void:
	var middle := MusicboxToy.seen_at(MusicboxToy.KEY)
	var arm := Vector2(0.009, 0.0)
	toy.press(0, middle + arm)
	for i in 90:
		toy.move(0, middle + arm.rotated(way * TAU * (i + 1) / 90.0))
		toy.advance(FRAME)
	toy.lift(0)


func test_turning_the_key_right_winds_it_and_it_plays() -> void:
	var toy := _toy()
	_wind(toy, 1.0)
	expect_eq(toy.state.wound, 0.0, "the other way the ratchet slips")
	_wind(toy, -1.0)
	expect_true(toy.state.wound > 2.0)
	expect_true(_sound.clanks >= 10)
	expect_true(_bumps.all.size() >= 2 and _bumps.all.size() <= 7, "few and light")
	for i in 270:
		toy.advance(FRAME)
	expect_true(_sound.plucks.size() >= 4)


func test_playing_never_shakes_the_phone() -> void:
	var toy := _toy()
	toy.greet()
	for i in 900:
		toy.advance(FRAME)
	expect_true(_sound.plucks.size() > 10)
	expect_eq(_bumps.all.size(), 0)


func test_a_finger_on_the_cylinder_holds_the_tune() -> void:
	var toy := _toy()
	toy.greet()
	for i in 90:
		toy.advance(FRAME)
	toy.press(0, MusicboxToy.seen_at(MusicboxToy.AXLE))
	for i in 30:
		toy.advance(FRAME)
	var heard := _sound.plucks.size()
	for i in 180:
		toy.advance(FRAME)
	expect_eq(_sound.plucks.size(), heard)
	toy.lift(0)
	for i in 270:
		toy.advance(FRAME)
	expect_true(_sound.plucks.size() > heard)


func test_a_finger_across_the_comb_plays_every_tooth_once() -> void:
	var toy := _toy()
	var from := MusicboxToy.seen_at(MusicboxToy.TIPS) + Vector2(0.0004, -0.006)
	toy.press(0, from)
	for i in 5:
		toy.move(0, from + Vector2(MusicboxToy.PITCH * 17.0 * (i + 1) / 5.0, 0.0))
	expect_eq(_sound.plucks, range(MusicboxSpec.TEETH))


func test_it_says_what_it_plays_and_when_it_wants_winding() -> void:
	var toy := _toy()
	expect_eq(toy.advice(), toy.spec.title)
	for i in 400:
		toy.advance(FRAME)
	expect_eq(toy.advice(), "Turn the key to wind it")
