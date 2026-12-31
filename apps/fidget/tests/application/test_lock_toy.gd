extends TestSuite
## The combination lock as the player meets it.


class Sound extends ToySound:
	var clanks := []
	func clank(metal: int, _strength: float, _side := 0.0) -> void:
		clanks.append(metal)


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 90.0

var _sound: Sound
var _bumps: Bumps


func _toy() -> LockToy:
	_sound = Sound.new()
	_bumps = Bumps.new()
	var toy := LockToy.new(MotionSensor.new(), _sound, _bumps)
	toy.dress(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/lock.json")), "steel")
	return toy


## A finger goes round the dial by so many marks.
func _dial(toy: LockToy, marks: float) -> void:
	var arm := Vector2(0.015, 0.0)
	toy.press(0, arm - LockToy.LOOKS_AT)
	var steps := ceili(absf(marks))
	for i in steps:
		toy.move(0, arm.rotated(marks * LockSpec.MARK * (i + 1) / steps) - LockToy.LOOKS_AT)
		toy.advance(FRAME)
	for i in 12:
		toy.advance(FRAME)  # the hand rests before it lets go
	toy.lift(0)


func _tap_shackle(toy: LockToy) -> void:
	toy.press(0, Vector2(0.0, 0.047) - LockToy.LOOKS_AT)
	toy.advance(FRAME)
	toy.lift(0)
	for i in 40:
		toy.advance(FRAME)


func _open(toy: LockToy) -> void:
	var code := toy.state.code
	var marks := LockSpec.MARKS
	_dial(toy, -(fposmod(toy.state.number() - code[0], marks) + 2 * marks))
	_dial(toy, fposmod(code[1] - toy.state.number(), marks) + marks)
	_dial(toy, -fposmod(toy.state.number() - code[2], marks))


func test_following_the_tag_opens_it_and_shutting_gives_new_numbers() -> void:
	var toy := _toy()
	_open(toy)
	expect_eq(toy.state.right, 3)
	expect_eq(toy.advice(), LockToy.PULL)
	_tap_shackle(toy)
	expect_true(toy.state.open)
	expect_true(_sound.clanks.has(LockToy.Metal.OPENS))
	var before := toy.state.code
	_tap_shackle(toy)
	expect_false(toy.state.open)
	expect_true(_sound.clanks.has(LockToy.Metal.SHUTS))
	expect_true(toy.state.code != before)
	expect_true(toy.is_resting())
	_open(toy)
	_tap_shackle(toy)
	expect_true(toy.state.open, "and again")


func test_locked_it_only_gives_a_little() -> void:
	var toy := _toy()
	_tap_shackle(toy)
	expect_false(toy.state.open)
	expect_eq(_bumps.all.size(), 1)


func test_the_advice_follows_the_dial() -> void:
	var toy := _toy()
	expect_true(toy.advice().contains(str(toy.state.code[0])))
	_dial(toy, -(fposmod(toy.state.number() - toy.state.code[0], 40.0) + 80.0))
	expect_true(toy.advice().contains(str(toy.state.code[1])))


func test_turning_does_not_buzz() -> void:
	var toy := _toy()
	_dial(toy, -30.0)
	expect_true(_sound.clanks.size() >= 8, "%d ticks" % _sound.clanks.size())
	expect_true(_bumps.all.size() <= 1, "%d bumps" % _bumps.all.size())
	var before := _bumps.all.size()
	for i in 200:
		toy.advance(FRAME)
	expect_eq(_bumps.all.size(), before)


func test_its_greeting_is_heard_and_not_felt() -> void:
	var toy := _toy()
	toy.greet()
	for i in 200:
		toy.advance(FRAME)
	expect_true(_sound.clanks.size() > 3 and _bumps.all.is_empty() and toy.is_resting())


func test_beside_the_lock_nothing_happens() -> void:
	expect_false(_toy().press(0, Vector2(0.0, -0.045)))
