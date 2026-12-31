extends TestSuite
## The favourites lie on top.

const CASE: Array[String] = ["spinner", "sand", "bowl", "slime"]
const DAY := 86400


class Watch extends Clock:
	var now := 1_800_000_000
	func now_unix() -> int:
		return now


var _watch := Watch.new()


func test_a_new_player_sees_the_case_as_it_is() -> void:
	expect_eq(PlayLog.new(MemoryStore.new(), _watch, CASE).order(), CASE)


func test_the_most_played_is_on_top_and_stays_so() -> void:
	var store := MemoryStore.new()
	var played := PlayLog.new(store, _watch, CASE)
	played.add("slime", 60.0)
	played.add("bowl", 50.0)
	played.add("bowl", 50.0)
	var wanted: Array[String] = ["bowl", "slime", "spinner", "sand"]
	expect_eq(played.order(), wanted)
	expect_eq(PlayLog.new(store, _watch, CASE).order(), wanted)


func test_only_looking_moves_nothing() -> void:
	var played := PlayLog.new(MemoryStore.new(), _watch, CASE)
	played.add("slime", 5.0)
	expect_eq(played.order(), CASE)


func test_a_new_favourite_overtakes_an_old_one() -> void:
	var played := PlayLog.new(MemoryStore.new(), _watch, CASE)
	played.add("bowl", 1000.0)
	_watch.now += 28 * DAY
	played.add("slime", 400.0)
	expect_true(absf(played.seconds_of("bowl") - 250.0) < 0.1)
	expect_eq(played.order()[0], "slime")
	_watch.now -= 90 * DAY
	played.add("sand", 1.0)
	expect_true(played.seconds_of("bowl") < 250.1, "a clock set back adds nothing")


func test_a_damaged_save_or_a_strange_toy_does_no_harm() -> void:
	var store := MemoryStore.new()
	store.save_dict(PlayLog.KEY, {"seconds": {"bowl": "much", "slime": NAN, "yoyo": 900.0}, "at": "now"})
	var played := PlayLog.new(store, _watch, CASE)
	played.add("yoyo", 100.0)
	played.add("bowl", INF)
	expect_eq(played.order(), CASE)
