extends Node
## Saves PNGs of the living village, stars, the Journal (outfits,
## achievements, Barnaby's book), a technique page, stepping stones and the
## Zen Garden, and prints how long Zen puzzles take to grow:
##   godot --path . --resolution 720x1560 tools/capture_growth.tscn -- <output folder>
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
	App.wallet.earn_acorns(20000)
	# Every Village chapter solved restores every building.
	for level in range(7, App.restoration.buildings.size() * Restoration.PUZZLES_EACH):
		App.progress.record(App.POOL, level, true, 3)
	for level in 7:
		App.campaign.complete(level, level % 3 != 1, 20 if level % 2 == 0 else 900)
	App.restoration.sync()
	App.restored_waiting.clear()
	_learn_a_technique()
	var main: Control = load("res://src/presentation/main.tscn").instantiate()
	add_child(main)
	await _wait(1.0)
	App.router.go(App.VILLAGE)
	await _wait(1.5)
	await _shot("growth-0-village-news")
	App.router.current()._frame.close_sheet()
	await _wait(2.5)
	await _shot("growth-1-village-life")
	App.router.go(App.DISTRICT, {"district": "village"})
	await _wait(1.4)
	await _shot("growth-2-stars-path")
	App.router.go(App.PUZZLE, {"level": 7})
	await _wait(1.0)
	var screen: Control = App.router.current()
	var report := App.campaign.complete(7, true, 30)
	screen._open_sheet(SolvedPanel.new(report, true, "Level 8 cleared!", screen._subtitle(), "NEXT LEVEL"), false)
	await _wait(2.2)
	await _shot("growth-3-solved-stars")
	App.router.go(App.JOURNAL)
	await _wait(1.4)
	var journal: Control = App.router.current()
	for i in 4:
		journal._frame.scroll.scroll_vertical = 900 + i * 1100
		await _wait(0.5)
		await _shot("growth-4-journal-%d" % i)
	for id: String in Techniques.IDS:
		if App.techniques.is_learned(id):
			journal._open_page(id)
			break
	await _wait(1.6)
	await _shot("growth-5-technique-page")
	App.router.go(App.PUZZLE, {"pool": "lantern_garden", "level": 0})
	await _wait(1.4)
	await _shot("growth-6-stones")
	App.router.go(App.ZEN)
	await _wait(1.0)
	await _shot("growth-7-zen")
	_time_zen()
	App.router.go(App.ZEN, {"auto": true, "size": 7, "band": 2})
	await _wait(4.0)
	await _shot("growth-8-zen-puzzle")
	get_tree().quit()


## Shows a hint on a half-solved Village level, so the book has a page.
func _learn_a_technique() -> void:
	var puzzle := App.campaign.puzzle(12)
	var state := BoardState.new(puzzle)
	for i in 2:
		state = state.with_cell(puzzle.solution[i], CellState.PIECE)
	var hint := App.hints.peek(state)
	print("CAPTURE hint: ", hint.kind if hint != null else "none", " ", hint.reason if hint != null else "")
	App.techniques.learn(hint, state)


func _time_zen() -> void:
	for size in ZenGarden.SIZES:
		for band in [1, 3]:
			var started := Time.get_ticks_msec()
			var puzzle := App.zen.grow(size, band)
			print("CAPTURE zen %dx%d band %d: %d ms, got band %d" % [size, size, band, Time.get_ticks_msec() - started, puzzle.band if puzzle != null else -1])


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join(shot_name + ".png"))
