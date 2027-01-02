extends TestSuite
## The days of play: flowers, moments and gifts.

const TOYS: Array[String] = ["spinner", "sand", "bowl"]


func _book(store: KeyValueStore) -> DayBook:
	return DayBook.new(store, TOYS)


func test_one_flower_a_day_and_none_is_ever_lost() -> void:
	var store := MemoryStore.new()
	var book := _book(store)
	expect_true(book.play("sand", 100))
	expect_false(book.play("bowl", 100), "one a day")
	expect_true(book.play("bowl", 109), "after a week away it simply goes on")
	expect_eq(_book(store).count(), 2)
	expect_eq(_book(store).flowers[0].toy, "sand")


func test_the_moment_makes_todays_flower_glow() -> void:
	var store := MemoryStore.new()
	var book := _book(store)
	book.play("sand", 100)
	expect_false(book.is_done(100))
	book.finish("bowl", 100)
	book.finish("bowl", 101)
	expect_eq(book.count(), 2)
	expect_true(_book(store).is_done(101))
	expect_eq(_book(store).flowers[0].toy, "bowl")
	expect_false(book.is_done(102))


func test_a_changed_clock_neither_cheats_nor_blocks() -> void:
	var book := _book(MemoryStore.new())
	book.play("sand", 100)
	expect_false(book.play("sand", 99), "flying west brings no second flower")
	book.play("sand", 9000)
	expect_true(book.play("sand", 101), "a clock once far ahead blocks nothing")


func test_gifts_come_after_so_many_days_and_are_told_once() -> void:
	var store := MemoryStore.new()
	var book := _book(store)
	for day in 7:
		expect_true(book.gift_waiting() == null or day >= 3)
		book.play("sand", 100 + day * 2)
	expect_eq(book.gift_waiting().material, "galaxy")
	book.gift_told()
	expect_eq(book.gift_waiting().material, "gold")
	book.gift_told()
	expect_true(_book(store).gift_waiting() == null)
	expect_eq(Gift.after(7).days, 14)
	expect_true(Gift.after(30) == null)


func test_a_damaged_save_keeps_what_can_be_read() -> void:
	var store := MemoryStore.new()
	store.save_dict(DayBook.KEY, {"flowers": [{"day": 5.0, "toy": "bowl", "glows": true}, 7, {"day": "x"}, {"day": 6.0, "toy": "yoyo"}], "seen": 900, "told": "no"})
	var book := _book(store)
	expect_eq(book.count(), 2)
	expect_eq(book.flowers[1].toy, "spinner")
	expect_eq(book.seen, 2)
	store.save_dict(DayBook.KEY, {"flowers": "gone"})
	expect_eq(_book(store).count(), 0)


func test_every_gift_is_a_real_material() -> void:
	var app: Node = load("res://src/config/app.gd").new()
	for gift in Gift.all():
		var kind: ToyKind = app.kind(gift.toy)
		expect_eq(kind.id, gift.toy)
		expect_true(kind.materials.has(gift.material), gift.title)
		expect_true(kind.materials[0] != gift.material)
	app.free()
