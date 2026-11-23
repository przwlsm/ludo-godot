extends Node
## Opens a puzzle with the How to play guide and saves a PNG of every page,
## mid-animation, for reviewing the guide without a phone:
##   godot --path . --resolution 720x1560 tools/capture_guide.tscn -- <output folder>
## Run it off screen with the Dummy audio driver.

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	DirAccess.make_dir_recursive_absolute(_out)
	var main: Control = load("res://src/presentation/main.tscn").instantiate()
	add_child(main)
	await _wait(1.0)
	App.router.go(App.PUZZLE)
	await _wait(1.2)
	var screen: Control = App.router._current
	screen._show_guide()
	var guide: HowToPlay = screen._sheet._holder.get_child(0)
	for page in guide._pages.size():
		guide._show_page(page)
		await _wait(3.2)
		await _shot("guide-%d" % (page + 1))
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
