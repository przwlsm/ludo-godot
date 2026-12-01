extends Node
## Plays the tutorial through and saves a PNG at each step, for reviewing it
## without a phone:
##   godot --path . --resolution 720x1560 tools/capture_tutorial.tscn -- <output folder>
## Run it off screen with the Dummy audio driver. It marks the dev save's
## tutorial as done, like a real playthrough.

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	DirAccess.make_dir_recursive_absolute(_out)
	var main: Control = load("res://src/presentation/main.tscn").instantiate()
	add_child(main)
	await _wait(1.0)
	App.router.go(App.TUTORIAL)
	await _wait(1.6)
	var screen: Control = App.router._current
	await _shot("tutorial-1-intro")
	await _wait(10.0 + 0.8)
	await _shot("tutorial-1b-nudge")  # quiet for 10 s: Barnaby lights the tile
	var session: PuzzleSession = screen._session
	session.tap_places = true
	session.tap(21)  # wrong: shares a column with a given panda
	await _wait(1.2)
	await _shot("tutorial-2-oops")
	session.undo()
	session.tap(20)
	await _wait(2.0)
	await _shot("tutorial-3-solved")
	screen._advance()
	await _wait(1.6)
	await _shot("tutorial-4-lesson2")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
