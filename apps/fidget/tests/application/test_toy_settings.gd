extends TestSuite

const TOYS := {"spinner": ["steel", "brass"], "cradle": ["steel", "stone"]}


func _data(toy: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/toys/%s.json" % toy))


func test_choices_are_remembered_for_each_toy() -> void:
	var store := MemoryStore.new()
	var settings := ToySettings.new(store, TOYS)
	settings.choose("spinner", "brass")
	settings.vibration = false
	settings.tune("cradle", "swing/air", 0.2)
	var again := ToySettings.new(store, TOYS)
	expect_eq(again.material_of("spinner"), "brass")
	expect_eq(again.material_of("cradle"), "steel")
	expect_eq(again.vibration, false)
	expect_eq(again.tuned("cradle"), {"swing/air": 0.2})
	expect_eq(again.tuned("spinner"), {})


func test_a_save_from_the_first_version_still_counts() -> void:
	var store := MemoryStore.new()
	store.save_dict(ToySettings.KEY, {"material": "brass", "volume": 0.5, "tuned": {"touch/assist": 2.0}})
	var settings := ToySettings.new(store, TOYS)
	expect_eq(settings.material_of("spinner"), "brass")
	expect_eq(settings.volume, 0.5)
	expect_eq(settings.tuned("spinner"), {"touch/assist": 2.0})


func test_a_damaged_save_gives_the_defaults() -> void:
	var store := MemoryStore.new()
	store.save_dict(ToySettings.KEY, {"materials": {"spinner": "gold", "cradle": 4}, "volume": "loud", "vibration": 3, "tuned": {"cradle": {"a": "x", "b": NAN, "c": 9.0}}})
	var settings := ToySettings.new(store, TOYS)
	expect_eq(settings.material_of("spinner"), "steel")
	expect_eq(settings.material_of("cradle"), "steel")
	expect_eq(settings.volume, 0.8)
	expect_eq(settings.vibration, true)
	expect_eq(settings.tuned("cradle"), {"c": 9.0})


func test_an_unknown_material_is_refused() -> void:
	var settings := ToySettings.new(MemoryStore.new(), TOYS)
	settings.choose("cradle", "gold")
	settings.choose("yoyo", "steel")
	expect_eq(settings.material_of("cradle"), "steel")
	expect_eq(settings.material_of("yoyo"), "")


func test_tuned_numbers_lie_over_the_data_without_changing_it() -> void:
	var settings := ToySettings.new(MemoryStore.new(), TOYS)
	settings.tune("spinner", "materials/steel/bearing", 0.5)
	settings.tune("spinner", "new/part", 1.0)
	var data := {"materials": {"steel": {"bearing": 0.1, "density": 7000.0}}}
	var out := settings.over("spinner", data)
	expect_eq(out.materials.steel.bearing, 0.5)
	expect_eq(out.materials.steel.density, 7000.0)
	expect_eq(data.materials.steel.bearing, 0.1)
	settings.forget_tuning("spinner")
	expect_eq(settings.over("spinner", data), data)


func test_every_material_has_its_own_sound() -> void:
	for toy: Array in [["spinner", SpinnerSpec.MATERIALS], ["cradle", CradleSpec.MATERIALS]]:
		var seen := []
		for name_of: String in toy[1]:
			var notes := ToyVoice.from_dict(_data(toy[0]).materials[name_of].voice).notes
			expect_false(seen.has(notes), "%s %s is its own" % [toy[0], name_of])
			seen.append(notes)


func test_every_tuning_row_is_a_real_number_in_range() -> void:
	for toy: Array in [["spinner", SpinnerSpec.MATERIALS, TuningRows.SPINNER], ["cradle", CradleSpec.MATERIALS, TuningRows.CRADLE]]:
		for material: String in toy[1]:
			for row: Array in toy[2]:
				var value := TuningCard.value_at(_data(toy[0]), TuningCard.path_of(row, material), -1.0)
				expect_true(value >= row[2] and value <= row[3], "%s %s is %s" % [toy[0], row[0], value])
