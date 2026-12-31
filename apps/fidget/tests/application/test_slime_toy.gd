extends TestSuite
## The slime as the player meets it.


class Sound extends ToySound:
	var clanks := 0
	var pops := 0
	func clank(_metal: int, _strength: float, _side := 0.0) -> void:
		clanks += 1
	func pop(_strength: float, _side: float, _note: float, _ring: float) -> void:
		pops += 1


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 90.0

var _sound: Sound
var _bumps: Bumps


func _toy() -> SlimeToy:
	_sound = Sound.new()
	_bumps = Bumps.new()
	var toy := SlimeToy.new(MotionSensor.new(), _sound, _bumps)
	toy.dress(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/slime.json")), "pearl")
	return toy


func test_holding_still_is_silent_and_does_not_shake() -> void:
	var toy := _toy()
	toy.press(0, Vector2.ZERO)
	toy.advance(FRAME)
	expect_eq(_bumps.all.size(), 1, "one light tap as the finger sinks in")
	toy.state.bubbles.clear()
	var heard := _sound.clanks
	for i in 60:
		toy._next_bubble = 1.0
		toy.advance(FRAME)
	expect_eq(_bumps.all.size(), 1)
	expect_eq(_sound.clanks, heard)


func test_dragging_squelches_without_shaking() -> void:
	var toy := _toy()
	toy.press(0, Vector2(0.0, -0.03))
	toy.advance(FRAME)
	var heard := _sound.clanks
	for i in 60:
		toy._next_bubble = 1.0
		toy.move(0, Vector2(0.0, -0.03 + 0.001 * i))
		toy.advance(FRAME)
	expect_true(_sound.clanks > heard + 5)
	expect_eq(_bumps.all.size(), 1)


func test_a_bubble_pops_with_a_tap() -> void:
	var toy := _toy()
	toy.state = SlimePhysics.with_bubble(toy.state, Vector2(0.01, 0.0), 0.002, toy.spec)
	toy.state.bubbles[0].w = 1.0
	toy._since_bump = 1.0
	toy.press(0, Vector2(0.01, 0.0))
	toy.advance(FRAME)
	expect_true(_sound.pops > 0)
	expect_true(_bumps.all.size() > 0)


func test_beside_the_dish_nothing_happens() -> void:
	var toy := _toy()
	expect_false(toy.press(0, Vector2(0.05, 0.0)))
	expect_false(toy.is_held())
