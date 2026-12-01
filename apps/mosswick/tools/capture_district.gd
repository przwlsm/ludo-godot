extends Node
## Saves PNGs of the district map (Figma "Observatory Hill"): an open
## district as it opens (the next level in view), the same map scrolled to the
## top and to the bottom, and a district that isn't open yet:
##   godot --path . --resolution 720x1560 tools/capture_district.tscn -- <output folder>
## It only looks; it never solves or restores anything.

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	DirAccess.make_dir_recursive_absolute(_out)
	var main: Control = load("res://src/presentation/main.tscn").instantiate()
	add_child(main)
	await _wait(1.2)
	for district: DistrictInfo in App.districts():
		App.router.go(App.DISTRICT, {"district": district.id})
		await _wait(1.4)
		await _close_news()
		await _shot("map-%s" % district.id)
		if not App.is_district_open(district):
			continue
		var scroll: ScrollContainer = App.router._current._frame.scroll
		scroll.scroll_vertical = 0
		await _wait(0.5)
		await _shot("map-%s-top" % district.id)
		scroll.scroll_vertical = 100000
		await _wait(0.5)
		await _shot("map-%s-bottom" % district.id)
	get_tree().quit()


func _close_news() -> void:
	var screen: Variant = App.router._current
	if "_frame" in screen and screen._frame != null and screen._frame.close_sheet():
		await _wait(0.6)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
	print("saved ", shot_name)
