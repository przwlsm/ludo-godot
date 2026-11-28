extends Node
## Shows the Title and Village screens, then plays the Puzzle screen through a
## few moments and saves a PNG of each, for
## reviewing the look and motion without a phone:
##   godot --path . --resolution 720x1560 tools/capture.tscn -- <output folder>
## Run it off screen with the Dummy audio driver. It plays the current level
## for real, so the dev machine's save records a solve.

const SHOTS := ["1-start", "2-playing", "3-hint", "4-solved", "5-settings", "0a-title", "0b-village", "2a-placing", "3a-celebrating"]

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	DirAccess.make_dir_recursive_absolute(_out)
	var main: Control = load("res://src/presentation/main.tscn").instantiate()
	add_child(main)
	await _wait(1.6)
	await _shot(SHOTS[5])
	App.router.go(App.VILLAGE)
	await _wait(1.6)
	await _shot(SHOTS[6])
	App.router.go(App.PUZZLE)
	await _wait(1.4)
	await _shot(SHOTS[0])
	var screen: Control = App.router._current
	if screen._sheet != null:  # the first-puzzle How to play guide
		screen._sheet.dismiss()
		await _wait(0.5)
	var session: PuzzleSession = screen._session
	var solution := session.puzzle.solution
	# A few right moves, some leaves, and one rule break.
	session.tap_places = true
	session.tap(solution[0])
	await _wait(0.25)
	session.tap(solution[1])
	await _wait(0.12)
	await _shot(SHOTS[7])  # mid-grow, spores rising
	await _wait(0.13)
	var wrong := _touching(session.puzzle, solution[0])
	session.tap(wrong)
	await _wait(0.6)
	await _shot(SHOTS[1])
	session.undo()
	await _wait(0.3)
	var patterns_before := App.preferences.flag("region_patterns")
	App.preferences.set_value("region_patterns", true)
	screen._show_settings()
	await _wait(1.2)
	await _shot(SHOTS[4])
	screen._sheet.dismiss()
	await _wait(0.5)
	if App.wallet.lamps == 0:
		App.wallet.earn_lamps(1)  # earlier captures spent the dev save's lamps
	screen._ask_hint()
	await _wait(1.6)
	await _shot(SHOTS[2])
	App.preferences.set_value("region_patterns", patterns_before)
	screen._close_hint()
	await _wait(0.3)
	session.tap_places = true
	for cell in solution:
		if not session.state.is_piece(cell):
			session.tap(cell)
			await _wait(0.12)
	await _wait(0.35)
	await _shot(SHOTS[8])  # the light wave crossing the board
	await _wait(2.65)
	await _shot(SHOTS[3])
	get_tree().quit()


func _touching(puzzle: Puzzle, cell: int) -> int:
	for other in puzzle.neighbours(cell):
		if not puzzle.is_solution_cell(other):
			return other
	return cell


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(_out.path_join(shot_name + ".png"))
	print("saved ", shot_name)
