extends Node
## Saves PNGs of the Trophy Cabinet: the top, two scrolled views of the badge
## grid, one badge up close, and the Journal's cabinet shelf:
##   godot --path . --resolution 720x1560 tools/capture_trophies.tscn -- <output folder>
## It only looks; it never earns anything.

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	DirAccess.make_dir_recursive_absolute(_out)
	var main: Control = load("res://src/presentation/main.tscn").instantiate()
	add_child(main)
	await _wait(1.2)
	App.router.go(App.TROPHIES)
	await _wait(1.4)
	var screen: Control = App.router._current
	if screen._frame.close_sheet():
		await _wait(0.6)
	await _shot("trophies-1-top")
	for i in 2:
		screen._frame.scroll.scroll_vertical = 1250 * (i + 1)
		await _wait(0.5)
		await _shot("trophies-%d-grid" % (i + 2))
	screen._frame.scroll.scroll_vertical = 100000
	await _wait(0.5)
	await _shot("trophies-4-bottom")
	screen._open(App.achievements.list()[1])
	await _wait(1.0)
	await _shot("trophies-5-detail")
	App.router.go(App.JOURNAL)
	await _wait(1.4)
	var journal: Control = App.router._current
	journal._frame.close_sheet()
	for child: Control in journal._frame.body.get_children():
		if child is TrophyShelf:
			journal._frame.scroll.scroll_vertical = int(child.position.y - 60)
	await _wait(0.6)
	await _shot("trophies-6-journal")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
	print("saved ", shot_name)
