extends SceneTree
## Headless test runner:
##   godot --headless --path . -s res://tests/run_tests.gd
## Runs every "test_" method in the suites below and the shared kit's own suites,
## and exits with 1 on any failure.

const SUITES := [
	"res://tests/domain/test_rules.gd",
	"res://tests/domain/test_deductions.gd",
	"res://tests/domain/test_engine.gd",
	"res://tests/domain/test_puzzle_bank.gd",
	"res://tests/domain/test_shapes.gd",
	"res://tests/application/test_session.gd",
	"res://tests/application/test_services.gd",
	"res://tests/application/test_meta.gd",
	"res://tests/application/test_tutorial.gd",
	"res://tests/application/test_account.gd",
	"res://tests/application/test_invites.gd",
	"res://tests/application/test_growth.gd",
	"res://tests/application/test_perks.gd",
	"res://tests/application/test_journeys.gd",
	"res://tests/application/test_rewards.gd",
	"res://tests/application/test_league.gd",
	"res://tests/application/test_entitlements.gd",
	"res://tests/test_board_themes.gd",
	"res://tests/test_presentation_data.gd",
	"res://tests/test_architecture.gd",
]


func _initialize() -> void:
	var failed: int = await TestRunner.run(SUITES + GodotKitTests.SUITES)
	quit(1 if failed > 0 else 0)
