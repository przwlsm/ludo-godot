extends Node
## Opens every screen and sheet once and saves a PNG of each, for reviewing
## the look without a phone (the play-through lives in capture.gd):
##   godot --path . --resolution 450x975 tools/capture_screens.tscn -- <output folder>
## Run it off screen with the Dummy audio driver. It only looks; it never buys,
## restores or solves anything.

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	DirAccess.make_dir_recursive_absolute(_out)
	var main: Control = load("res://src/presentation/main.tscn").instantiate()
	add_child(main)
	await _wait(1.4)
	for entry: Array in [
		["s1-story", App.STORY, {}],
		["s2-village", App.VILLAGE, {}],
		["s3-district", App.DISTRICT, {"district": "village"}],
		["s4-observatory", App.DISTRICT, {"district": "observatory"}],
		["s5-daily", App.DAILY, {}],
		["s6-market", App.MARKET, {}],
		["s7-journal", App.JOURNAL, {}],
		["s11-friends", App.FRIENDS, {}],
		["s12-account", App.ACCOUNT, {}],
		["s13-trophies", App.TROPHIES, {}],
	]:
		App.router.go(entry[1], entry[2])
		await _wait(1.3)
		await _close_news()
		await _shot(entry[0])
	App.router.go(App.VILLAGE)
	await _wait(1.2)
	var village: Control = App.router._current
	await _close_news()
	for child: Control in village._frame.body.get_children():
		if child is PanelContainer and child.get_child(0) is VBoxContainer and child.get_child(0).get_child(0) is SectionTitle:
			village._frame.scroll.scroll_vertical = int(child.position.y - 40)
			break
	await _wait(0.6)
	await _shot("s2b-restore-section")
	village._frame.scroll.scroll_vertical = 0
	village._open_building(App.restoration.buildings[0])
	await _wait(1.2)
	await _shot("s8-restore")
	village._sheet.dismiss()
	await _wait(0.5)
	village._frame._open_settings()
	await _wait(1.2)
	await _shot("s9-settings")
	village._frame.close_sheet()
	App.router.go(App.PUZZLE)
	await _wait(1.2)
	App.router._current._show_out_of_lamps()
	await _wait(1.2)
	await _shot("s10-lamps")
	get_tree().quit()


## Closes a news card (today's gift, achievements) so the screen shows.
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
