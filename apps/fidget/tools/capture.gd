extends SceneTree
## Off-screen pictures of the app at many screen shapes and moments:
##   godot --path . --audio-driver Dummy --position 5000,5000 -s res://tools/capture.gd -- OUT_FOLDER [name part]

const PHONE := Vector2i(480, 1040)
## name, window, pixels a unit, screen, what to set up
const SHOTS := [
	["home-phone", PHONE, 1.3, "home", {}],
	["home-dark", PHONE, 1.3, "home", {"dark": 1.0}],
	["home-small", Vector2i(480, 800), 1.5, "home", {}],
	["home-tablet", Vector2i(768, 1024), 0.95, "home", {}],
	["home-wide", Vector2i(1280, 800), 1.0, "home", {}],
	["home-fold", Vector2i(900, 840), 1.2, "home", {}],
	["splash-1", PHONE, 1.3, "splash", {"time": 0.0}],
	["splash-2", PHONE, 1.3, "splash", {"time": 0.7}],
	["splash-3", PHONE, 1.3, "splash", {"time": 1.7}],
	["splash-4", PHONE, 1.3, "splash", {"time": 2.15}],
	["splash-5", PHONE, 1.3, "splash", {"time": 2.5}],
	["cradle-steel", PHONE, 1.3, "cradle", {"material": "steel", "ui": true}],
	["cradle-steel-out", PHONE, 1.3, "cradle", {"material": "steel", "angle": [-0.55, 0.0, 0.0, 0.0, 0.0]}],
	["cradle-steel-fast", PHONE, 1.3, "cradle", {"material": "steel", "angle": [-0.2, 0.0, 0.0, 0.0, 0.0], "speed": [6.0, 0.0, 0.0, 0.0, 0.0]}],
	["cradle-brass", PHONE, 1.3, "cradle", {"material": "brass", "angle": [0.0, 0.0, 0.0, 0.4, 0.4], "ui": true}],
	["cradle-ceramic", PHONE, 1.3, "cradle", {"material": "ceramic", "ui": true}],
	["cradle-stone", PHONE, 1.3, "cradle", {"material": "stone", "angle": [-0.3, 0.0, 0.0, 0.0, 0.0], "ui": true}],
	["cradle-dark", PHONE, 1.3, "cradle", {"material": "steel", "dark": 1.0}],
	["cradle-tablet", Vector2i(1280, 800), 1.0, "cradle", {"material": "steel", "angle": [-0.5, -0.5, 0.0, 0.0, 0.0], "ui": true}],
	["slider-titanium", PHONE, 1.3, "slider", {"material": "titanium", "ui": true, "place": Vector2(0.0, 0.005)}],
	["slider-flame", PHONE, 1.3, "slider", {"material": "flame", "place": Vector2(0.0, -0.005)}],
	["slider-copper", PHONE, 1.3, "slider", {"material": "copper", "place": Vector2(0.013, 0.015)}],
	["slider-zirconium", PHONE, 1.3, "slider", {"material": "zirconium", "place": Vector2(-0.004, 0.009), "angle": 0.12}],
	["slider-dark", PHONE, 1.3, "slider", {"material": "zirconium", "dark": 1.0, "place": Vector2(0.0, 0.015)}],
	["slider-wide", Vector2i(1280, 800), 1.0, "slider", {"material": "copper", "ui": true, "place": Vector2(0.0, 0.005)}],
	["bubbles-candy", PHONE, 1.3, "bubbles", {"material": "candy", "ui": true}],
	["bubbles-candy-down", PHONE, 1.3, "bubbles", {"material": "candy", "down": [0, 1, 5, 9, 10, 14, 19, 20], "half": 6}],
	["bubbles-jelly", PHONE, 1.3, "bubbles", {"material": "jelly", "down": [2, 5, 6, 12, 17, 22], "half": 9}],
	["bubbles-clay", PHONE, 1.3, "bubbles", {"material": "clay", "down": [0, 3, 5, 6, 9, 10, 20, 23]}],
	["bubbles-night", PHONE, 1.3, "bubbles", {"material": "night", "dark": 1.0, "down": [1, 4, 11, 14, 18]}],
	["bubbles-turn", PHONE, 1.3, "bubbles", {"material": "candy", "turn": 0.9, "down": [1, 4, 11]}],
	["bubbles-wide", Vector2i(1280, 800), 1.0, "bubbles", {"material": "jelly", "ui": true}],
	["spinner-steel", PHONE, 1.3, "spinner", {"material": "steel", "ui": true}],
	["spinner-fast", PHONE, 1.3, "spinner", {"material": "brass", "spin": 60.0}],
	["spinner-card", Vector2i(480, 800), 1.5, "spinner", {"material": "ceramic", "card": true}],
	["spinner-wide", Vector2i(1200, 540), 1.5, "spinner", {"material": "plastic", "ui": true}],
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var app := root.get_node("App")
	app.settings._store = MemoryStore.new()
	root.size_changed.disconnect(app._fit_window)
	var host := Control.new()
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(host)
	var taken := 0
	for shot: Array in SHOTS:
		if args.size() > 1 and not shot[0].contains(args[1]):
			continue
		root.size = shot[1]
		root.content_scale_factor = shot[2]
		for i in 14:
			await process_frame
		var screen := _screen(app, shot[3], shot[4])
		host.add_child(screen)
		await process_frame
		_pose(app, screen, shot[3], shot[4])
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [args[0], shot[0]])
		taken += 1
		for child in host.get_children():
			child.free()
	print("captured %d" % taken)
	quit()


func _screen(app: Node, name_of: String, pose: Dictionary) -> Control:
	if name_of in ["home", "splash"]:
		var home: Control = load(app.SCREENS.home).new()
		home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return home
	app.settings._materials[name_of] = pose.get("material", "steel")
	var screen: Control = load(app.SCREENS.toy).new()
	screen.setup({"toy": name_of})
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return screen


func _pose(app: Node, screen: Control, name_of: String, pose: Dictionary) -> void:
	screen.set_process(false)
	if name_of in ["home", "splash"]:
		for card: Control in screen.cards:
			if card.toy != null:
				card.toy.show_off(MotionReading.new(), 0.3)
				card.toy.dark = pose.get("dark", 0.0)
				card.view.show_toy(card.toy, 1.0 / 60.0)
		if name_of == "splash":
			var splash: Control = load("res://src/presentation/shell/splash.gd").new(screen)
			screen.get_parent().add_child(splash)
			splash.set_process(false)
			splash._time = pose.time
			splash._toy.state.spin = splash.spin_at(pose.time)
			splash._toy.state.seen_spin = splash._toy.state.spin
			splash._show(1.0 / 60.0)
		return
	var toy: RefCounted = screen._toy
	toy.dark = pose.get("dark", 0.0)
	if name_of == "cradle":
		for i in 5:
			toy.state.angle[i] = pose.get("angle", [0.0, 0.0, 0.0, 0.0, 0.0])[i]
			toy.state.speed[i] = pose.get("speed", [0.0, 0.0, 0.0, 0.0, 0.0])[i]
	elif name_of == "slider":
		toy.state.place = pose.get("place", Vector2.ZERO)
		toy.state.angle = pose.get("angle", 0.0)
	elif name_of == "bubbles":
		for i: int in pose.get("down", []):
			toy.state.depth[i] = toy.spec.high * 2.0
		if pose.has("half"):
			toy.state.depth[pose.half] = toy.spec.high * 0.7
			toy.dents[pose.half] = Vector2(0.0015, 0.001)
		toy.state.turn = pose.get("turn", 0.0)
	else:
		toy.state.angle = 0.35
		toy.state.seen_spin = pose.get("spin", 0.0)
	screen._view.show_toy(toy, 1.0 / 60.0)
	for control: Control in [screen._bar, screen._home, screen._gear, screen._note]:
		control.modulate.a = 1.0 if pose.get("ui", false) else 0.0
	if pose.get("card", false):
		screen._open(load("res://src/presentation/toy/settings_card.gd").new(app.settings, false))
