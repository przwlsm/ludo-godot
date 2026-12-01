extends Node
## Saves PNGs of the first-launch welcome (avatar, username check, email)
## and the problem popup:
##   godot --path . --resolution 720x1560 tools/capture_welcome.tscn -- <output folder>
## It talks to the real server for the username check when one is set up.

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	DirAccess.make_dir_recursive_absolute(_out)
	var main: Control = load("res://src/presentation/main.tscn").instantiate()
	add_child(main)
	await _wait(1.0)
	App.router.go(App.WELCOME, {"then": App.VILLAGE})
	await _wait(1.4)
	await _shot("welcome-1")
	var screen: Variant = App.router._current
	screen._pick_avatar("woods")
	screen._name.input.text = "Moss Keeper"
	screen._on_name_typed("Moss Keeper")
	await _wait(0.4)
	await _shot("welcome-2-rule")
	screen._name.input.text = "MossKeeper"
	screen._on_name_typed("MossKeeper")
	screen._email.input.text = "keeper@example.com"
	screen._refresh_start()
	await _wait(3.0)
	await _shot("welcome-3-checked")
	App.report(NetReply.refused(ServerMessage.of(404, {"code": "PGRST202", "message": "Could not find the function public.username_available"})), "Sign-up isn't open yet")
	await _wait(1.0)
	await _shot("welcome-4-problem")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
	print("saved ", shot_name)
