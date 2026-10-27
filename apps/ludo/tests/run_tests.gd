extends SceneTree
## Headless test runner:
##   godot --headless --path . -s res://tests/run_tests.gd
## Runs every "test_" method in the suites below and exits with 1 on any failure.

const SUITES := [
	"res://tests/domain/test_board.gd",
	"res://tests/domain/test_move_validator.gd",
	"res://tests/domain/test_game_engine.gd",
	"res://tests/domain/test_variants.gd",
	"res://tests/domain/test_progression.gd",
	"res://tests/domain/test_cups.gd",
	"res://tests/domain/test_tournament.gd",
	"res://tests/application/test_strategies.gd",
	"res://tests/application/test_game_session.gd",
	"res://tests/application/test_profile_service.gd",
]


func _initialize() -> void:
	var passed := 0
	var failed := 0
	for path in SUITES:
		var script: GDScript = load(path)
		for method in script.get_script_method_list():
			var test_name: String = method.name
			if not test_name.begins_with("test_"):
				continue
			var suite: TestSuite = script.new()
			suite.call(test_name)
			if suite.failures.is_empty():
				passed += 1
			else:
				failed += 1
				for failure in suite.failures:
					printerr("FAIL %s :: %s  %s" % [path.get_file(), test_name, failure])
	print("%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)
