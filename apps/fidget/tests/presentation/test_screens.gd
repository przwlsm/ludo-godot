extends TestSuite
## The collection and the way between its screens.


func test_every_finished_toy_has_all_its_parts() -> void:
	for kind: ToyKind in load("res://src/config/app.gd").new().toys:
		if not kind.ready:
			continue
		expect_true(FileAccess.file_exists(kind.data_path), kind.data_path)
		var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(kind.data_path))
		var toy: Toy = kind.make_toy.call(MotionSensor.new(), ToySound.new(), ToyHaptics.new())
		var view: ToyView = kind.make_view.call()
		for material: String in kind.materials:
			toy.dress(data, material)
			view.wear(data.materials[material].look)
			toy.greet()
			toy.advance(0.02)
			view.show_toy(toy, 0.02)
			expect_true(not toy.is_resting(), "%s %s is alive when it opens" % [kind.id, material])
		view.free()


func test_the_way_from_the_well_starts_and_ends_exactly() -> void:
	var well := ToyLayout.in_well(Rect2(20, 200, 160, 160), Vector2(0.04, 0.04))
	var hand := ToyLayout.on(Rect2(0, 0, 400, 800), Vector2(0.04, 0.04))
	expect_eq(ToyLayout.between(well, hand, 0.0).centre, well.centre)
	expect_true(is_equal_approx(ToyLayout.between(well, hand, 1.0).scale, hand.scale))
	var half := ToyLayout.between(well, hand, 0.5)
	expect_true(half.scale > well.scale and half.scale < hand.scale)


func test_no_toy_is_left_alone_in_a_row() -> void:
	expect_eq(HomeScreen.columns_for(330.0, 4), 2)
	expect_eq(HomeScreen.columns_for(700.0, 4), 2)
	expect_eq(HomeScreen.columns_for(1200.0, 4), 4)
	expect_eq(HomeScreen.columns_for(700.0, 6), 3)
	expect_eq(HomeScreen.columns_for(200.0, 10), 2)
