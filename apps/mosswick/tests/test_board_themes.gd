extends TestSuite
## Every board theme in data/board_themes/ has the fields from game-spec §11.1,
## so a theme made in docs/art/board-styles/board-designer.html can be dropped in.

const DIR := "res://data/board_themes"
const COLOURS := ["tray", "trayDark", "pool", "badge", "badgeText", "mark"]
const FRACTIONS := ["round", "gap", "depth"]
const DEFAULT := "Storybook Paper"


func test_every_theme_is_complete() -> void:
	var themes := _themes()
	expect_true(themes.size() >= 4, "expected the four 1.0 themes")
	for file: String in themes:
		var t: Dictionary = themes[file]
		expect_true(t.get("name", "") is String and t.name != "", "%s: name" % file)
		expect_true(t.get("label", "") is String and t.label != "", "%s: label" % file)
		for key: String in COLOURS:
			expect_true(Color.html_is_valid(str(t.get(key, ""))), "%s: %s is not a colour" % [file, key])
		var regions: Array = t.get("regions", [])
		expect_eq(regions.size(), 10, "%s: regions" % file)
		for colour in regions:
			expect_true(Color.html_is_valid(str(colour)), "%s: region %s is not a colour" % [file, colour])
		for key: String in FRACTIONS:
			var value = t.get(key)
			expect_true((value is float or value is int) and value >= 0.0 and value < 1.0, "%s: %s" % [file, key])
		expect_true(t.get("autoDarkMark") is bool, "%s: autoDarkMark" % file)


func test_names_are_unique_and_default_exists() -> void:
	var names := []
	for t: Dictionary in _themes().values():
		expect_false(names.has(t.name), "duplicate theme %s" % t.name)
		names.append(t.name)
	expect_true(names.has(DEFAULT), "the default theme is missing")


func _themes() -> Dictionary:
	var found := {}
	for file in DirAccess.get_files_at(DIR):
		if file.ends_with(".json"):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [DIR, file]))
			expect_true(parsed is Dictionary, "%s is not a JSON object" % file)
			if parsed is Dictionary:
				found[file] = parsed
	return found
