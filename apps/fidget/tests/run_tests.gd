extends SceneTree
## Headless test runner:
##   godot --headless --path . -s res://tests/run_tests.gd
## Runs every "test_" method in the suites below and the shared kit's own suites,
## and exits with 1 on any failure.

const SUITES := [
	"res://tests/domain/test_spinner_physics.gd",
	"res://tests/domain/test_cradle_physics.gd",
	"res://tests/domain/test_bubble_physics.gd",
	"res://tests/domain/test_slider_physics.gd",
	"res://tests/application/test_spinner_toy.gd",
	"res://tests/application/test_cradle_toy.gd",
	"res://tests/application/test_bubble_toy.gd",
	"res://tests/application/test_slider_toy.gd",
	"res://tests/application/test_toy_settings.gd",
	"res://tests/presentation/test_toy_layout.gd",
	"res://tests/presentation/test_screens.gd",
	"res://tests/test_architecture.gd",
]


func _initialize() -> void:
	var failed: int = await TestRunner.run(SUITES + GodotKitTests.SUITES)
	quit(1 if failed > 0 else 0)
