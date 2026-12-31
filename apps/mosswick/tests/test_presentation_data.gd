extends MossTestSuite
## Board themes and piece sets come from data files, so they are checked like
## any outside input: bad values fall back, bad paths are refused.


func test_theme_rejects_missing_regions_and_clamps_shape() -> void:
	expect_null(BoardTheme.from_dict({"name": "Broken", "regions": ["#fff"]}))
	var regions := []
	for i in 10:
		regions.append("#336699")
	var theme := BoardTheme.from_dict({"name": "Odd", "regions": regions, "round": 9, "tray": "not a colour", "gap": "wide"})
	expect_eq(theme.round, 0.5)
	expect_eq(theme.tray, BoardTheme.new().tray)
	expect_eq(theme.gap, BoardTheme.new().gap)


func test_region_colours_differ_for_touching_regions() -> void:
	var theme := BoardTheme.fallback()
	var puzzle := small_puzzle()
	var colours := theme.colours_for(puzzle)
	expect_eq(colours.size(), 5)
	var unique := {}
	for colour in colours:
		unique[colour] = true
	expect_eq(unique.size(), 5, "every region gets its own colour")


func test_piece_set_refuses_paths_outside_its_folder() -> void:
	expect_null(PieceSet.from_dict({"id": "x", "folder": "res://src", "body": "body.svg", "faces": {"calm": "face-calm.svg"}}))
	expect_null(PieceSet.from_dict({"id": "x", "folder": "res://assets/pieces/../../src", "body": "body.svg", "faces": {"calm": "face-calm.svg"}}))
	var sneaky := PieceSet.from_dict({"id": "x", "folder": "res://assets/pieces/red_panda", "body": "../../../project.godot", "faces": {"calm": "face-calm.svg"}})
	expect_null(sneaky, "a body outside the folder leaves the set unusable")


func test_shipped_piece_set_loads() -> void:
	var mosscaps := PieceSet.from_dict(Catalog.read_json("res://data/piece_sets/mosscap.json"))
	expect_true(mosscaps != null, "the default set loads")
	if mosscaps != null:
		expect_eq(mosscaps.noun, "mosscap")
		expect_true(mosscaps.tail != null and mosscaps.faces.size() == PieceSet.MOODS.size())
		expect_eq(mosscaps.accessories.size(), PieceSet.DISTRICTS.size(), "a cap for every district")
	var data := Catalog.read_json("res://data/piece_sets/red_panda.json")
	var pandas := PieceSet.from_dict(data)
	expect_true(pandas != null)
	if pandas != null:
		expect_eq(pandas.noun, "panda")
		expect_true(pandas.tail != null and pandas.faces.size() == PieceSet.MOODS.size())
		expect_eq(pandas.accessories.size(), PieceSet.DISTRICTS.size())


func test_hint_copy_names_the_unit() -> void:
	var hint := Hint.new(Hint.DEDUCTION, "last_space", 1)
	hint.focus.append(small_puzzle().columns()[2])
	hint.place = PackedInt32Array([7])
	expect_eq(HintCopy.title(hint, 1, "panda", "pandas"), "This column has just one spot left.")


func test_board_speech_reads_a_tile() -> void:
	var puzzle := small_puzzle()
	var state := board(puzzle, [1], [0])
	expect_eq(BoardSpeech.cell(state, 1, "panda", false, false, false), "Row 1, column 2, patch 1: panda")
	expect_eq(BoardSpeech.cell(state, 0, "panda", true, false, true), "Row 1, column 1, patch 1, dots: leaf, hint")
	expect_eq(BoardSpeech.cell(state, 24, "panda", false, true, false), "Row 5, column 5, patch 5: empty, breaks a rule")


func test_every_region_has_its_own_pattern() -> void:
	expect_eq(RegionPatterns.NAMES.size(), RegionPatterns.COUNT)
	var unique := {}
	for name: String in RegionPatterns.NAMES:
		unique[name] = true
	expect_eq(unique.size(), RegionPatterns.COUNT)


func test_district_refuses_art_outside_assets_and_bad_ids() -> void:
	expect_null(DistrictInfo.from_dict({"id": "no spaces", "name": "Bad"}))
	expect_null(DistrictInfo.from_dict({"id": "ok", "name": ""}))
	var sneaky := DistrictInfo.from_dict({"id": "ok", "name": "Ok", "art": "res://assets/../project.godot", "pool": "bad pool"})
	expect_eq(sneaky.art, "", "art outside assets/ is dropped")
	expect_eq(sneaky.pool, "", "an invalid pool means not open")
	var outside := DistrictInfo.from_dict({"id": "ok", "name": "Ok", "art": "res://src/x.png"})
	expect_eq(outside.art, "")


func test_district_list_skips_junk_and_caps_size() -> void:
	var entries := [42, "text", {"id": "a", "name": "A"}]
	for i in DistrictInfo.MAX_DISTRICTS + 5:
		entries.append({"id": "d%d" % i, "name": "D"})
	var list := DistrictInfo.list_from({"districts": entries})
	expect_eq(list.size(), DistrictInfo.MAX_DISTRICTS)
	expect_eq(list[0].id, "a")
	expect_eq(DistrictInfo.list_from({"districts": "nope"}).size(), 0)


func test_district_map_fields_are_read_safely() -> void:
	var long := "x".repeat(200)
	var info := DistrictInfo.from_dict({
		"id": "ok", "name": "Ok", "tagline": "Hill", "summit": "Top", "sky_top": "#112233", "sky_bottom": "not a colour",
		"focus": 7.0, "chapters": ["One", 5, long, "Four"], "lines": ["First line"],
	})
	expect_eq(info.summit, "Top")
	expect_eq(info.map_style, "sky", "no map style: the sky")
	expect_eq(DistrictInfo.from_dict({"id": "ok", "name": "Ok", "map": "road"}).map_style, "road")
	expect_eq(DistrictInfo.from_dict({"id": "ok", "name": "Ok", "map": "lava"}).map_style, "sky", "unknown styles fall back")
	expect_eq(info.sky_top, Color("#112233"))
	expect_eq(info.sky_bottom, DistrictInfo.new().sky_bottom, "a bad colour keeps the default")
	expect_eq(info.focus, 1.0, "focus is clamped")
	expect_eq(info.chapter_name(0), "One")
	expect_eq(info.chapter_name(1), "", "a number is not a name")
	expect_eq(info.chapter_name(2), "", "a name that's too long is dropped")
	expect_eq(info.chapter_name(3), "Four", "later chapters keep their places")
	expect_eq(info.chapter_name(9), "")
	expect_eq(info.chapter_line(4), "First line", "lines repeat")
	var plain := DistrictInfo.from_dict({"id": "ok", "name": "Ok", "tagline": "Hill", "chapters": "nope"})
	expect_eq(plain.chapter_name(0), "")
	expect_eq(plain.chapter_line(0), "Hill", "no lines: the tagline")


func test_shipped_districts_load_with_art() -> void:
	var list := DistrictInfo.list_from(Catalog.read_json("res://data/districts.json"))
	expect_true(list.size() >= 1)
	for info in list:
		expect_true(ResourceLoader.exists(info.art), "%s has its painting" % info.id)


func test_theme_switches_are_read_and_capped() -> void:
	var regions := []
	for i in 10:
		regions.append("#336699")
	var flat := BoardTheme.from_dict({"name": "Flat", "regions": regions, "flat": true, "showLabel": false, "feet": false, "shine": 9.0, "lipShade": -1.0})
	expect_true(flat.flat)
	expect_false(flat.show_label)
	expect_false(flat.feet)
	expect_eq(flat.shine, 0.6, "shine is capped")
	expect_eq(flat.lip_shade, 0.0, "lip shade is clamped")
	var plain := BoardTheme.from_dict({"name": "Plain", "regions": regions, "flat": "yes"})
	expect_false(plain.flat, "a wrong type keeps the molded tray")
	expect_true(plain.show_label and plain.feet)


func test_joined_theme_values_are_read_and_capped() -> void:
	var data := Catalog.read_json("res://data/board_themes/storybook_paper.json")
	var story := BoardTheme.from_dict(data)
	expect_true(story != null and story.joined, "Storybook Paper is a joined theme")
	data["lineWidth"] = 5.0
	data["regionAlpha"] = 0.0
	data["line"] = "ink"
	var odd := BoardTheme.from_dict(data)
	expect_eq(odd.line_width, 0.2, "outline width capped")
	expect_eq(odd.region_alpha, 0.3, "wash never vanishes")
	expect_eq(odd.line, BoardTheme.new().line, "a bad colour keeps the default ink")


func test_every_sound_builds() -> void:
	var started := Time.get_ticks_msec()
	var sounds := MossSounds.build_all()
	for sound_name: String in MossSounds.LENGTHS:
		var stream: AudioStreamWAV = sounds.get(sound_name)
		expect_true(stream != null and stream.data.size() > 0, "sound %s builds" % sound_name)
	print("  (sounds built in %d ms)" % (Time.get_ticks_msec() - started))


func test_every_feel_is_a_short_valid_pattern() -> void:
	var kinds := Haptics.Kind.values()
	for feel: String in MossFeedback.FEELS:
		var steps: Array = MossFeedback.FEELS[feel]
		expect_true(not steps.is_empty() and steps.size() <= Haptics.MAX_STEPS, feel)
		for step: Array in steps:
			expect_true(step[0] is int and step[0] >= 0 and step[0] <= 1000, "%s delay" % feel)
			expect_true(kinds.has(step[1]), "%s kind" % feel)
	# The moments that matter most on the board all have a feel.
	for feel in ["tap", "panda", "panda_off", "leaf", "oops", "hint", "solve", "reward"]:
		expect_true(MossFeedback.FEELS.has(feel), feel)


func test_haptics_are_quiet_off_the_phone() -> void:
	Haptics.pattern([[0, Haptics.Kind.HEAVY], "junk", [5, Haptics.Kind.TICK], []])
	Haptics.play(Haptics.Kind.DOUBLE)
	Haptics.pulse(99999)
	expect_true(true, "nothing breaks on a desktop or in a test run")


func test_painted_skin_loads_and_refuses_paths_outside_its_folder() -> void:
	var forest := BoardTheme.from_dict(Catalog.read_json("res://data/board_themes/firefly_forest.json"))
	expect_true(forest != null and forest.is_night() and forest.is_gem(), "Firefly Forest is a night gem theme")
	for part: String in BoardTheme.SKIN_PARTS:
		expect_true(forest.skin_texture(part) != null, "Firefly Forest paints its %s" % part)
	var data := Catalog.read_json("res://data/board_themes/firefly_forest.json")
	data["skin"] = {"tile": "res://src/config/app.gd", "frame": "res://assets/theme/../../project.godot", "button": "user://x.png", "owl": 7, "frameHole": [0.9, 0.9, 0.5, 0.5]}
	var bad := BoardTheme.from_dict(data)
	expect_true(bad.skin.is_empty(), "only pictures inside the theme art folder")
	expect_eq(bad.frame_hole, Rect2(0.14, 0.16, 0.72, 0.72), "an impossible frame hole falls back")
	expect_true(bad.skin_texture("tile") == null, "no picture, no texture")


func test_every_building_has_its_own_picture() -> void:
	for building in Building.list_from(Catalog.read_json("res://data/buildings.json")):
		expect_true(BuildingArt.KINDS.has(building.id), "%s has a picture" % building.id)
		expect_eq(BuildingArt.ACCENTS[building.id].size(), building.styles.size(), "%s: a colour per style" % building.id)


func test_brushing_clears_all_the_moss() -> void:
	for kind: String in BuildingArt.KINDS:
		var art := BuildingArt.new(kind, 0, 0.0, 1.0)
		art.size = Vector2(620, 470)
		expect_eq(art.moss(), 1.0)
		expect_eq(art.brush_at(Vector2(-500, -500), 20.0), 0, "a miss clears nothing")
		for x in range(0, 640, 40):
			for y in range(0, 480, 40):
				art.brush_at(Vector2(x, y), RestoreMoment.BRUSH)
		expect_eq(art.moss(), 0.0, "%s: every clump is in reach" % kind)
		art.free()


func test_headings_fit_the_room_they_get() -> void:
	var label := FitLabel.new("Zen Garden", Fonts.TITLE)
	for width: float in [500.0, 150.0, 110.0]:
		label.size = Vector2(width, 80)
		label._fit()
		var fs := label.get_theme_font_size("font_size")
		for line in label.text.split("\n"):
			expect_true(Fonts.display(700).get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= width, "%s fits %d" % [line, width])
	label.size = Vector2(500, 80)
	label._fit()
	expect_eq(label.text, "Zen Garden", "one line again when there is room")
	expect_eq(label.get_theme_font_size("font_size"), Fonts.TITLE)
	label.free()


func test_long_button_labels_stay_inside_the_button() -> void:
	var button := CandyButton.new("Lamp packs", Tones.HONEY, "lamp", 100)
	button.size = Vector2(700, 100)
	expect_eq(button.fitted_size(Fonts.HEADING), Fonts.HEADING, "roomy: full size")
	button.size = Vector2(230, 100)
	expect_true(button.fitted_size(Fonts.HEADING) < Fonts.HEADING, "tight: smaller")
	button.free()
