extends SceneTree
## Headless test runner:
##   godot --headless --path . -s res://tests/run_tests.gd
## Runs every "test_" method in the suites below and the shared kit's own suites,
## and exits with 1 on any failure.

const SUITES := [
	"res://tests/domain/test_board.gd",
	"res://tests/domain/test_move_validator.gd",
	"res://tests/domain/test_game_engine.gd",
	"res://tests/domain/test_variants.gd",
	"res://tests/domain/test_progression.gd",
	"res://tests/domain/test_economy.gd",
	"res://tests/domain/test_cups.gd",
	"res://tests/domain/test_tournament.gd",
	"res://tests/application/test_strategies.gd",
	"res://tests/application/test_game_session.gd",
	"res://tests/application/test_profile_service.gd",
	"res://tests/application/test_accounts.gd",
	"res://tests/test_architecture.gd",
]


func _initialize() -> void:
	var failed: int = await TestRunner.run(SUITES + GodotKitTests.SUITES)
	quit(1 if failed > 0 else 0)
