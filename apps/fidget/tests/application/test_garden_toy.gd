extends TestSuite
## The garden as the player meets it.


class Sound extends ToySound:
	var pitches := []
	func clank_at(_metal: int, _strength: float, _side: float, _later: float, pitch: float) -> void:
		pitches.append(pitch)


const TOYS: Array[String] = ["spinner", "sand"]
const FRAME := 1.0 / 60.0

var _sound: Sound


func _garden(days: int, seen := -1) -> GardenToy:
	var book := DayBook.new(MemoryStore.new(), TOYS)
	for day in days:
		book.play("sand", 20819 + day)
	book.seen = days if seen < 0 else seen
	_sound = Sound.new()
	return GardenToy.new(MotionSensor.new(), _sound, ToyHaptics.new(), book)


func test_flowers_stand_apart_and_inside_the_bowl() -> void:
	for i in GardenPlan.BED:
		var stands := GardenPlan.stands(i).origin
		expect_true(Vector2(stands.x, stands.z).length() < 4.6)
		for j in i:
			expect_true(stands.distance_to(GardenPlan.stands(j).origin) > 0.75, "%d %d" % [i, j])


func test_a_touched_flower_rings_nods_and_tells_its_day() -> void:
	var garden := _garden(3)
	var at := GardenToy.seen_at(GardenPlan.head(1))
	garden.press(0, at)
	garden.advance(FRAME)
	expect_eq(garden.flower_at(at), 1)
	expect_eq(_sound.pitches.size(), 1)
	expect_true(garden.nods[1].length() > 0.0)
	expect_eq(garden.advice(), "2 January")
	garden.lift(0)
	for i in 600:
		garden.advance(FRAME)
	expect_true(garden.nods[1].length() < 0.02, "it comes to rest")


func test_a_new_flower_opens_once() -> void:
	var garden := _garden(2, 1)
	expect_true(is_equal_approx(garden.grown[1], GardenToy.BUD))
	garden.greet()
	for i in 240:
		garden.advance(FRAME)
	expect_eq(garden.grown[1], 1.0)
	expect_eq(garden._book.seen, 2)


func test_a_swipe_shows_the_month_before() -> void:
	var garden := _garden(35)
	expect_eq(garden.flowers.size(), 5)
	garden.press(0, Vector2(-0.04, -0.05))
	garden.move(0, Vector2(0.0, -0.05))
	garden.lift(0)
	for i in 60:
		garden.advance(FRAME)
	expect_eq(garden.bed, 0)
	expect_eq(garden.flowers.size(), 30)
	garden.turn_to(-1)
	garden.advance(FRAME)
	expect_eq(garden.bed, 0, "there is nothing before the first")


func test_it_says_when_the_next_gift_comes() -> void:
	for pair: Array in [[0, "first flower"], [2, "1 more day"], [3, "4 more days"], [30, "30 days"]]:
		var garden := _garden(pair[0])
		garden.greet()
		expect_true(garden.advice().contains(pair[1]), garden.advice())
