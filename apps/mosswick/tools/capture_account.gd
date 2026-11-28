extends Node
## Saves PNGs of the Account screen's sign-up and sign-in forms and the
## Settings entry, for reviewing them without a phone:
##   godot --path . --resolution 720x1560 tools/capture_account.tscn -- <output folder>
## The forms only show when supabase.cfg names a project; nothing is sent
## unless a button is pressed, and this script presses none.

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	DirAccess.make_dir_recursive_absolute(_out)
	var main: Control = load("res://src/presentation/main.tscn").instantiate()
	add_child(main)
	await _wait(1.4)
	await _shot("account-0-title")
	App.router.go(App.ACCOUNT)
	await _wait(1.4)
	await _shot("account-1-create")
	var screen: Control = App.router._current
	screen._set_mode(1)
	await _wait(0.8)
	await _shot("account-2-sign-in")
	screen._code_sent = true  # as if "Send code" had answered
	screen._rebuild()
	await _wait(0.8)
	await _shot("account-3-code")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
