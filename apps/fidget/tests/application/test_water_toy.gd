extends TestSuite
## The floating lights as the player meets them.


class Sound extends ToySound:
	var clanks := []
	var pops := 0
	func clank(metal: int, _strength: float, _side := 0.0) -> void:
		clanks.append(metal)
	func pop(_strength: float, _side: float, _note: float, _ring: float) -> void:
		pops += 1


class Bumps extends ToyHaptics:
	var all := []
	func bump(strength: float) -> void:
		all.append(strength)


const FRAME := 1.0 / 90.0

var _sound: Sound
var _bumps: Bumps


func _toy() -> WaterToy:
	_sound = Sound.new()
	_bumps = Bumps.new()
	var toy := WaterToy.new(MotionSensor.new(), _sound, _bumps)
	toy.dress(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/water.json")), "ivory")
	return toy


func _run(toy: WaterToy, frames: int) -> void:
	for i in frames:
		toy.advance(FRAME)


func test_a_touch_makes_a_ring_a_sound_and_one_light_tap() -> void:
	var toy := _toy()
	toy.press(0, Vector2(0.03, 0.0))
	_run(toy, 10)
	expect_eq(toy.state.rings.size(), 1)
	expect_true(_sound.clanks.has(WaterToy.Metal.DIP))
	expect_eq(_sound.pops, 1)
	_run(toy, 90)
	expect_eq(_bumps.all.size(), 1, "holding still does nothing more")


func test_stirring_sounds_but_never_shakes() -> void:
	var toy := _toy()
	toy.press(0, Vector2(-0.04, -0.03))
	for i in 60:
		toy.move(0, Vector2(-0.04 + 0.0012 * i, -0.03))
		toy.advance(FRAME)
	expect_true(_sound.clanks.size() > 3)
	expect_eq(_bumps.all.size(), 1)


func test_its_drop_is_heard_not_felt() -> void:
	var toy := _toy()
	toy.greet()
	_run(toy, 20)
	expect_eq(_sound.pops, 1)
	expect_eq(_bumps.all.size(), 0)
	expect_false(toy.is_resting())


func test_beside_the_dish_nothing_happens() -> void:
	expect_false(_toy().press(0, Vector2(0.08, 0.0)))


func test_a_finger_meets_the_water_where_it_is_seen() -> void:
	# Seen through the same eye as the picture, from the water to the screen and back.
	for on: Vector2 in [Vector2(0.03, 0.08), Vector2(-0.05, -0.07), Vector2.ZERO]:
		var eye := Vector3(0.0, WaterToy.MIDDLE + sin(WaterToy.LOOKS_DOWN) * WaterToy.AWAY, cos(WaterToy.LOOKS_DOWN) * WaterToy.AWAY)
		var ray := Vector3(on.x, 0.0, -on.y) - eye
		var ahead := Vector3(0.0, -sin(WaterToy.LOOKS_DOWN), -cos(WaterToy.LOOKS_DOWN))
		var up := Vector3(0.0, cos(WaterToy.LOOKS_DOWN), -sin(WaterToy.LOOKS_DOWN))
		ray *= WaterToy.AWAY / ray.dot(ahead)
		expect_true(WaterToy.water_at(Vector2(ray.x, ray.dot(up))).distance_to(on) < 0.0001)
