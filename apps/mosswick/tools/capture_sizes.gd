extends Node
## Opens every screen at one window size, saves a PNG of each and reports any
## part that sticks out of the screen. The layout scales evenly, so only the
## shape matters: use a window that fits the monitor (625x1000 for a 1600x2560
## tablet, 450x1000 for a 1080x2400 phone). Run once per shape, off screen:
##   godot --path . --borderless --resolution 625x1000 --position -9000,-9000 \
##     --audio-driver Dummy tools/capture_sizes.tscn -- <output folder>
## Plays on an in-memory save, so the real one is never touched.

const EDGE := 2.0
## Text and buttons keep at least this far from the sides.
const MARGIN := 14.0

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	DirAccess.make_dir_recursive_absolute(_out)
	Engine.time_scale = 2.5  # the waits are for animations; hurry them all
	App.store = MemoryStore.new()
	App._build_services()
	for flag in ["guide_seen", "tutorial_done", "onboarded", "guide_k2_seen"]:
		App.preferences.set_value(flag, true)
	HubFrame._week_gift_offered = true
	for level in 3:
		App.progress.record(App.POOL, level, true, 3)
	add_child(load("res://src/presentation/main.tscn").instantiate())
	print("window ", DisplayServer.window_get_size(), " design ", get_viewport().get_visible_rect().size)
	await _shot("title", 1.6)
	for entry: Array in [
		["story", App.STORY], ["welcome", App.WELCOME], ["tutorial", App.TUTORIAL],
		["village", App.VILLAGE], ["district", App.DISTRICT, {"district": "village"}],
		["daily", App.DAILY], ["market", App.MARKET], ["journal", App.JOURNAL],
		["friends", App.FRIENDS], ["account", App.ACCOUNT], ["trophies", App.TROPHIES],
		["themes", App.THEMES], ["zen", App.ZEN], ["puzzle", App.PUZZLE],
	]:
		App.router.go(entry[1], entry[2] if entry.size() > 2 else {})
		await get_tree().create_timer(1.3).timeout
		var screen: Variant = App.router.current()
		if "_frame" in screen and screen._frame != null and screen._frame.close_sheet():
			await get_tree().create_timer(0.6).timeout
		await _shot(entry[0], 0.1)
	App.router.current()._show_out_of_lamps()
	await _shot("puzzle-lamps", 1.0)
	App.router.current()._sheet.dismiss()
	await get_tree().create_timer(0.5).timeout
	App.router.current()._show_guide()
	await _shot("puzzle-guide", 1.0)
	App.router.current()._sheet.dismiss()
	await get_tree().create_timer(0.5).timeout
	App.router.current()._on_solved(true)
	await _shot("puzzle-win", 3.2)
	App.router.go(App.VILLAGE)
	await get_tree().create_timer(1.3).timeout
	App.router.current()._frame.close_sheet()
	await get_tree().create_timer(0.6).timeout
	App.router.current()._frame._open_settings()
	await _shot("village-settings", 1.0)
	App.router.current()._frame.close_sheet()
	await get_tree().create_timer(0.6).timeout
	App.router.current()._frame.open_week_gift()
	await _shot("village-gift", 1.0)
	App.router.current()._frame.close_sheet()
	await get_tree().create_timer(0.6).timeout
	App.router.current()._open_building(App.restoration.buildings[0])
	await _shot("village-building", 1.4)
	get_tree().quit()


func _shot(shot_name: String, wait: float) -> void:
	await get_tree().create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
	print("saved ", shot_name)
	_report(App.router.current(), shot_name, false)


## Prints readable or tappable parts outside the screen. Inside a scroller
## only sideways overflow counts; a sideways scroller is meant to overflow.
func _report(node: Node, shot_name: String, scrolls: bool) -> void:
	if node is ScrollContainer and node.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		return
	if node is Control:
		if not node.visible:
			return
		var view: Vector2 = get_viewport().get_visible_rect().size
		var rect: Rect2 = node.get_global_rect()
		if node is Label or node is BaseButton or node.focus_mode == Control.FOCUS_ALL:
			var side := rect.position.x < MARGIN or rect.end.x > view.x - MARGIN
			var tall := not scrolls and (rect.position.y < -EDGE or rect.end.y > view.y + EDGE)
			if side or tall:
				print("OUT ", shot_name, " ", node.get_class(), " ", node.get("text") if "text" in node else node.name, " ", rect)
	for child in node.get_children():
		_report(child, shot_name, scrolls or node is ScrollContainer)
