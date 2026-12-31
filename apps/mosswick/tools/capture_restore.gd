extends Node
## Saves PNGs of the restore moments: all six buildings (abandoned, restored),
## moss falling on the Village, the before/after sheet and the brush-off:
##   godot --path . --resolution 720x1560 tools/capture_restore.tscn -- <output folder>
## Plays on an in-memory save, so the real one is never touched.

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	DirAccess.make_dir_recursive_absolute(_out)
	App.store = MemoryStore.new()
	App._build_services()
	for flag in ["guide_seen", "tutorial_done", "onboarded", "guide_k2_seen"]:
		App.preferences.set_value(flag, true)
	var page := ColorRect.new()
	page.color = Palette.GLASS
	page.size = Vector2(720, 1560)
	add_child(page)
	for i in BuildingArt.KINDS.size():
		for side in 2:
			var art := BuildingArt.new(BuildingArt.KINDS[i], 0, side, 1.0 - side, true)
			art.position = Vector2(10 + side * 355, 10 + i * 205)
			art.size = Vector2(345, 198)
			page.add_child(art)
	await _shot("restore-0-buildings", 1.0)
	page.queue_free()
	add_child(load("res://src/presentation/main.tscn").instantiate())
	for level in 4:
		App.progress.record(App.POOL, level, true, 3)
	await _village()
	for level in range(4, 7):
		App.progress.record(App.POOL, level, true, 3)
	await _village()
	await _shot("restore-1-moss-falling", 0.55)
	await _shot("restore-2-village", 1.6)
	App.router.current()._open_building(App.restoration.buildings[0])
	await _shot("restore-3-before-after", 3.2)
	for level in range(7, 10):
		App.progress.record(App.POOL, level, true, 3)
	App.router.go(App.VILLAGE)
	await get_tree().create_timer(1.2).timeout
	App.router.current()._frame.close_sheet()
	var moment: RestoreMoment = App.router.current()._sheet._holder.get_child(0)
	await _shot("restore-4-brush", 0.4)
	for i in 12:
		moment._art.brush_at(Vector2(80 + i * 25, 180 + 90 * (i % 2)), RestoreMoment.BRUSH)
		await get_tree().create_timer(0.03).timeout
	await _shot("restore-5-brushing", 0.1)
	moment._wake()
	while moment._art.life < 0.9:
		await get_tree().process_frame
	await _shot("restore-6-restored", 0.15)
	await _shot("restore-7-gifts", 2.0)
	get_tree().quit()


func _village() -> void:
	App.router.go(App.VILLAGE)
	await get_tree().create_timer(0.7).timeout
	App.router.current()._frame.close_sheet()
	App.router.current()._frame.scroll.scroll_vertical = 850


func _shot(shot_name: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
	print("saved ", shot_name)
