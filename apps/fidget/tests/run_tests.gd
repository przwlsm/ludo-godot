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
	"res://tests/domain/test_sand_spec.gd",
	"res://tests/domain/test_balls_physics.gd",
	"res://tests/domain/test_pen_physics.gd",
	"res://tests/domain/test_ferro_physics.gd",
	"res://tests/domain/test_bowl_physics.gd",
	"res://tests/domain/test_lighter_physics.gd",
	"res://tests/domain/test_lock_physics.gd",
	"res://tests/domain/test_slime_physics.gd",
	"res://tests/domain/test_gyroball_physics.gd",
	"res://tests/domain/test_musicbox_physics.gd",
	"res://tests/domain/test_water_physics.gd",
	"res://tests/domain/test_switches_physics.gd",
	"res://tests/application/test_spinner_toy.gd",
	"res://tests/application/test_cradle_toy.gd",
	"res://tests/application/test_bubble_toy.gd",
	"res://tests/application/test_slider_toy.gd",
	"res://tests/application/test_sand_toy.gd",
	"res://tests/application/test_balls_toy.gd",
	"res://tests/application/test_pen_toy.gd",
	"res://tests/application/test_ferro_toy.gd",
	"res://tests/application/test_bowl_toy.gd",
	"res://tests/application/test_lighter_toy.gd",
	"res://tests/application/test_lock_toy.gd",
	"res://tests/application/test_slime_toy.gd",
	"res://tests/application/test_gyroball_toy.gd",
	"res://tests/application/test_musicbox_toy.gd",
	"res://tests/application/test_water_toy.gd",
	"res://tests/application/test_switches_toy.gd",
	"res://tests/application/test_toy_settings.gd",
	"res://tests/application/test_play_log.gd",
	"res://tests/application/test_day_book.gd",
	"res://tests/application/test_moments.gd",
	"res://tests/application/test_garden_toy.gd",
	"res://tests/presentation/test_toy_layout.gd",
	"res://tests/presentation/test_screens.gd",
	"res://tests/test_architecture.gd",
]


func _initialize() -> void:
	var failed: int = await TestRunner.run(SUITES + GodotKitTests.SUITES)
	quit(1 if failed > 0 else 0)
