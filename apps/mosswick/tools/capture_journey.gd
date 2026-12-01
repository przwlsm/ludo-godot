extends Node
## Saves PNGs of finishing a journey: the last level's result, the Journey
## screen's celebration with its first badge, and the Journal's badge shelf:
##   godot --path . --resolution 720x1560 tools/capture_journey.tscn -- <output folder>
## Plays in a throwaway save (a MemoryStore), never the dev save.

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	DirAccess.make_dir_recursive_absolute(_out)
	App.store = MemoryStore.new()
	App._build_services()
	for flag in ["guide_seen", "tutorial_done", "onboarded", "guide_k2_seen"]:
		App.preferences.set_value(flag, true)
	var pools := App.journey_pools()
	for pool in pools:
		var count := App.campaign_for(pool).level_count()
		for level in count:
			if pool != pools[pools.size() - 1] or level < count - 1:
				App.progress.record(pool, level, true, 3)
	App.restored_waiting.clear()
	var main: Control = load("res://src/presentation/main.tscn").instantiate()
	add_child(main)
	await _wait(1.0)
	App.router.go(App.VILLAGE)
	await _wait(1.4)
	await _shot("journey-0-village-before")
	var last := pools[pools.size() - 1]
	App.campaign_for(last).complete(App.campaign_for(last).level_count() - 1, true, 30)
	App.router.go(App.VILLAGE)
	await _wait(1.4)
	await _shot("journey-1-village-all-done")
	App.router.go(App.JOURNEY)
	await _wait(2.0)
	await _shot("journey-2-celebration")
	App.router.go(App.JOURNAL)
	await _wait(1.4)
	await _shot("journey-3-journal")
	get_tree().quit()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
	print("saved ", shot_name)
