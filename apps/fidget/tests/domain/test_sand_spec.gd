extends TestSuite
## A line in the sand has the shape dry sand really takes (docs/sand-plan.md).


func _spec(material: String) -> SandSpec:
	return SandSpec.from_dict(JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/sand.json")), material)


func test_no_slope_is_steeper_than_sand_can_stand() -> void:
	for material: String in SandSpec.MATERIALS:
		var spec := _spec(material)
		var angle := rad_to_deg(atan(spec.steepest))
		expect_true(angle > 30.0 and angle < 38.0, "%.0f degrees, dry sand 33-35" % angle)
		for tool: Vector2 in [spec.finger, spec.tooth]:
			for i in 200:
				var far := i * 0.0001
				var slope := absf(spec.profile(far + 0.0001, tool) - spec.profile(far, tool)) / 0.0001
				expect_true(slope < spec.steepest * 1.001, "%s at %.1f mm: %.2f" % [material, far * 1000.0, slope])


func test_the_ridges_hold_what_was_dug_out() -> void:
	for material: String in SandSpec.MATERIALS:
		var spec := _spec(material)
		for tool: Vector2 in [spec.finger, spec.tooth]:
			var dug := 0.0
			var heaped := 0.0
			for i in 4000:
				var high := spec.profile(i * 0.000005, tool) * 0.000005
				dug -= minf(high, 0.0)
				heaped += maxf(high, 0.0)
			expect_true(absf(heaped / dug - spec.kept) < 0.02, "%s: %.2f kept, meant %.2f" % [material, heaped / dug, spec.kept])


func test_a_line_is_deepest_in_the_middle_and_flat_far_away() -> void:
	var spec := _spec("white")
	expect_eq(spec.profile(0.0, spec.finger), -spec.finger.y)
	expect_eq(spec.profile(0.02, spec.finger), 0.0)
