extends Node
## Saves PNGs of the board theme look: the Market's Board Themes banner, the
## Board Themes screen (All, For sale) and a theme's full-screen preview, a puzzle in Firefly Forest at three moments (the forest, frame and
## tiles move), a mosscap landing, and the Settings picker:
##   godot --path . --resolution 720x1560 tools/capture_theme.tscn -- <output folder>
## It switches the dev save to Firefly Forest and leaves the default after.

var _out := ""


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0] if not args.is_empty() else OS.get_user_data_dir().path_join("captures")
	DirAccess.make_dir_recursive_absolute(_out)
	App.preferences.set_value("board_theme", "Firefly Forest")
	var main: Control = load("res://src/presentation/main.tscn").instantiate()
	add_child(main)
	await _wait(1.2)
	App.router.go(App.MARKET)
	await _wait(1.6)
	await _close_news()
	await _scroll_to_themes()
	await _shot("theme-1-market")
	App.router.go(App.THEMES, {"back": App.MARKET})
	await _wait(1.6)
	await _shot("theme-1a-themes")
	var shelf: Variant = App.router._current
	shelf._tabs._choose(2)
	await _wait(0.6)
	await _shot("theme-1b-for-sale")
	shelf._tabs._choose(0)
	shelf._cards[0].preview.emit()
	await _wait(1.6)
	await _shot("theme-1c-preview")
	shelf._preview.close()
	await _wait(0.5)
	App.router.go(App.PUZZLE)
	await _wait(1.6)
	var screen: Control = App.router._current
	if screen._sheet != null:
		screen._sheet.dismiss()
		await _wait(0.5)
	var session: PuzzleSession = screen._session
	session.tap_places = true
	for cell in session.puzzle.solution.slice(0, 2):
		session.tap(cell)
		await _wait(0.2)
	session.tap_places = false
	session.tap(session.puzzle.solution[2] + 1)
	await _wait(1.2)
	await _shot("theme-2-forest")
	await _wait(2.3)
	await _shot("theme-3-forest-later")
	session.tap_places = true
	session.tap(session.puzzle.solution[3])
	await _wait(0.15)
	await _shot("theme-4-mosscap-lands")
	screen._show_settings()
	await _wait(1.4)
	await _shot("theme-5-settings")
	App.preferences.set_value("board_theme", Preferences.DEFAULTS["board_theme"])
	get_tree().quit()


func _close_news() -> void:
	var screen: Variant = App.router._current
	if "_frame" in screen and screen._frame != null and screen._frame.close_sheet():
		await _wait(0.6)


func _scroll_to_themes() -> void:
	var screen: Variant = App.router._current
	for child: Control in screen._frame.body.get_children():
		if child is ThemesBanner:
			screen._frame.scroll.scroll_vertical = int(child.position.y - 260)
	await _wait(0.6)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
	print("saved ", shot_name)
