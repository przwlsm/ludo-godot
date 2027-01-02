extends SceneTree
## Off-screen pictures of the app at many screen shapes and moments:
##   godot --path . --audio-driver Dummy --position 5000,5000 -s res://tools/capture.gd -- OUT_FOLDER [name part]

const PHONE := Vector2i(480, 1040)
## name, window, pixels a unit, screen, what to set up
const SHOTS := [
	["home-phone", PHONE, 1.3, "home", {}],
	["home-gift", PHONE, 1.3, "home", {"days": 7, "gift": true}],
	["home-dark", PHONE, 1.3, "home", {"dark": 1.0}],
	["home-small", Vector2i(480, 800), 1.5, "home", {}],
	["home-tablet", Vector2i(768, 1024), 0.95, "home", {"days": 24}],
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
	["gyroball-blue", PHONE, 1.3, "gyroball", {"material": "blue", "ui": true, "spin": 700.0}],
	["gyroball-still", PHONE, 1.3, "gyroball", {"material": "blue", "spin": 0.0}],
	["gyroball-amber", PHONE, 1.3, "gyroball", {"material": "amber", "spin": 420.0, "ring": 0.6}],
	["gyroball-ruby", PHONE, 1.3, "gyroball", {"material": "ruby", "spin": 640.0, "ring": 2.0}],
	["gyroball-ice", PHONE, 1.3, "gyroball", {"material": "ice", "spin": 800.0, "ring": 1.2, "dark": 1.0}],
	["garden-one", PHONE, 1.3, "garden", {"material": "bowl", "days": 1, "ui": true}],
	["garden-week", PHONE, 1.3, "garden", {"material": "bowl", "days": 7}],
	["garden-month", PHONE, 1.3, "garden", {"material": "bowl", "days": 30}],
	["garden-night", PHONE, 1.3, "garden", {"material": "bowl", "days": 22, "dark": 1.0}],
	["gift-slime", PHONE, 1.3, "slime", {"material": "galaxy", "stir": 1}],
	["gift-spinner", PHONE, 1.3, "spinner", {"material": "gold", "ui": true}],
	["gift-water", PHONE, 1.3, "water", {"material": "moonlight", "after": [[0.24, 0.0, 0.0]]}],
	["gift-gyroball", PHONE, 1.3, "gyroball", {"material": "aurora", "spin": 700.0}],
	["switches-steel", PHONE, 1.3, "switches", {"material": "steel", "ui": true}],
	["switches-brass", PHONE, 1.3, "switches", {"material": "brass", "on": [0, 2, 3, 1], "wound": 0.6}],
	["switches-ivory", PHONE, 1.3, "switches", {"material": "ivory", "on": [2, 3], "key": 0.004}],
	["switches-night", PHONE, 1.3, "switches", {"material": "night", "on": [0, 1, 2, 3], "latched": true, "dark": 1.0}],
	["water-ivory", PHONE, 1.3, "water", {"material": "ivory", "ui": true, "after": [[0.17, 0.01, -0.03]]}],
	["water-lotus", PHONE, 1.3, "water", {"material": "lotus", "after": [[0.30, -0.02, 0.04], [0.10, 0.03, -0.05]]}],
	["water-sea", PHONE, 1.3, "water", {"material": "sea", "after": []}],
	["water-violet", PHONE, 1.3, "water", {"material": "violet", "after": [[0.24, 0.0, 0.0]], "slosh": 0.05, "dark": 1.0}],
	["musicbox-lullaby", PHONE, 1.3, "musicbox", {"material": "lullaby", "ui": true, "at": 0.0, "key": 0.5}],
	["musicbox-elise", PHONE, 1.3, "musicbox", {"material": "elise", "at": 0.3, "key": 1.6}],
	["musicbox-silent", PHONE, 1.3, "musicbox", {"material": "silent", "at": 0.6, "key": 2.6}],
	["musicbox-joy", PHONE, 1.3, "musicbox", {"material": "joy", "at": 0.8, "key": 0.0, "dark": 1.0}],
	["slime-pearl", PHONE, 1.3, "slime", {"material": "pearl", "ui": true, "stir": 1}],
	["slime-glitter", PHONE, 1.3, "slime", {"material": "glitter", "stir": 1, "held": true}],
	["slime-lime", PHONE, 1.3, "slime", {"material": "lime", "stir": 2}],
	["slime-violet", PHONE, 1.3, "slime", {"material": "violet", "stir": 8}],
	["slime-rest", PHONE, 1.3, "slime", {"material": "pearl", "dark": 1.0}],
	["lock-steel", PHONE, 1.3, "lock", {"material": "steel", "ui": true, "right": 1, "dial": 12}],
	["lock-open", PHONE, 1.3, "lock", {"material": "steel", "right": 3, "dial": 7, "out": 0.009}],
	["lock-brass", PHONE, 1.3, "lock", {"material": "brass", "dial": 33}],
	["lock-ocean", PHONE, 1.3, "lock", {"material": "ocean", "dial": 0}],
	["lock-coral", PHONE, 1.3, "lock", {"material": "coral", "dial": 21.5, "dark": 1.0}],
	["lighter-chrome", PHONE, 1.3, "lighter", {"material": "chrome", "ui": true}],
	["lighter-lit", PHONE, 1.3, "lighter", {"material": "chrome", "open": 2.95, "lit": 1.0}],
	["lighter-brass", PHONE, 1.3, "lighter", {"material": "brass", "open": 2.95, "sparks": true}],
	["lighter-black", PHONE, 1.3, "lighter", {"material": "black", "open": 1.2}],
	["lighter-rainbow", PHONE, 1.3, "lighter", {"material": "rainbow", "open": 2.95, "lit": 1.0, "dark": 1.0}],
	["bowl-bronze", PHONE, 1.3, "bowl", {"material": "bronze", "ui": true, "sing": 0.9, "at": 0.7}],
	["bowl-moon", PHONE, 1.3, "bowl", {"material": "moon", "sing": 0.35}],
	["bowl-deep", PHONE, 1.3, "bowl", {"material": "deep", "sing": 0.0}],
	["bowl-crystal", PHONE, 1.3, "bowl", {"material": "crystal", "sing": 0.7, "at": 3.6}],
	["ferro-black", PHONE, 1.3, "ferro", {"material": "black", "ui": true, "magnets": [[Vector2(0.002, 0.004), 1.0]], "for": 0.9}],
	["ferro-rest", PHONE, 1.3, "ferro", {"material": "black", "magnets": [], "for": 0.6}],
	["ferro-night", PHONE, 1.3, "ferro", {"material": "night", "magnets": [[Vector2(0.004, 0.012), 1.0]], "for": 0.35}],
	["ferro-gold", PHONE, 1.3, "ferro", {"material": "gold", "magnets": [[Vector2(-0.012, 0.012), 1.0], [Vector2(0.012, -0.014), 1.0]], "for": 0.9}],
	["ferro-violet", PHONE, 1.3, "ferro", {"material": "violet", "magnets": [[Vector2(0.0, -0.01), 1.0]], "for": 0.9}],
	["pen-clear", PHONE, 1.3, "pen", {"material": "clear", "ui": true}],
	["pen-amber", PHONE, 1.3, "pen", {"material": "amber", "down": 0.006}],
	["pen-coral", PHONE, 1.3, "pen", {"material": "coral", "down": 0.0035}],
	["pen-brass", PHONE, 1.3, "pen", {"material": "brass"}],
	["balls-steel", PHONE, 1.3, "balls", {"material": "steel", "ui": true}],
	["balls-brass", PHONE, 1.3, "balls", {"material": "brass", "roll": Vector2(3.0, -6.0)}],
	["balls-glass", PHONE, 1.3, "balls", {"material": "glass", "roll": Vector2(-2.0, 1.0)}],
	["balls-jade", PHONE, 1.3, "balls", {"material": "jade", "roll": Vector2(1.0, 2.0)}],
	["sand-white", PHONE, 1.3, "sand", {"material": "white", "ui": true, "draw": "rake"}],
	["sand-gold", PHONE, 1.3, "sand", {"material": "gold", "draw": "loops"}],
	["sand-rose", PHONE, 1.3, "sand", {"material": "rose", "draw": "cross"}],
	["sand-black", PHONE, 1.3, "sand", {"material": "black", "draw": "loops", "shake": 25}],
	["sand-wide", Vector2i(1280, 800), 1.0, "sand", {"material": "gold", "ui": true, "draw": "rake"}],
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
	app.days._store = MemoryStore.new()
	app.played._store = MemoryStore.new()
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
		if shot[4].has("draw"):
			await _draw(screen, shot[4])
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
		_plant(app, pose.get("days", 0))
		var home: Control = load(app.SCREENS.home).new()
		home.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		return home
	_plant(app, pose.get("days", 0))
	app.settings._materials[name_of] = pose.get("material", "steel")
	var screen: Control = load(app.SCREENS.toy).new()
	screen.setup({"toy": name_of})
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return screen


func _plant(app: Node, days: int) -> void:
	app.days.flowers.clear()
	for i in days:
		app.days.play(app.toys[(i * 7 + 3) % app.toys.size()].id, 20800 + i)
		if i % 3 != 1:
			app.days.finish(app.toys[(i * 7 + 3) % app.toys.size()].id, 20800 + i)
	app.days.see_all()
	app.days.told = 4


func _pose(app: Node, screen: Control, name_of: String, pose: Dictionary) -> void:
	screen.set_process(false)
	if name_of in ["home", "splash"]:
		for card: Control in screen.cards:
			if card.toy != null:
				card.toy.show_off(MotionReading.new(), 0.3)
				card.toy.dark = pose.get("dark", 0.0)
				card.view.show_toy(card.toy, 1.0 / 60.0)
		if pose.has("gift"):
			app.days.told = 1
			screen._hand_over_gift()
			screen._settings.rows.get_child(1).open = 1.0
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
	elif name_of == "garden":
		toy.time = 1.0
	elif name_of == "switches":
		for part: int in pose.get("on", []):
			toy.state.snaps[part].at = 1.0
			toy.state.snaps[part].home = 1.0
		toy.state.snaps[4].at = -1.0 + pose.get("wound", 0.0)
		toy.state.key.deep = pose.get("key", 0.0)
		if pose.get("latched", false):
			toy.state.button.latched = true
			toy.state.button.deep = 0.0027
	elif name_of == "water":
		for ring: Array in pose.after:
			toy.state.rings.append(Vector4(ring[1], ring[2], ring[0], toy.spec.dent))
		toy.state.slosh = Vector2(pose.get("slosh", 0.0), 0.0)
	elif name_of == "musicbox":
		toy.state.place = pose.at
		toy.state.key = pose.key
		toy.state.speed = 0.06
		toy.rang[4] = 0.05
	elif name_of == "gyroball":
		toy.state.spin = pose.spin
		toy.state.ring_angle = pose.get("ring", 0.3)
		toy.state.wheel_angle = 0.4
		toy._light(2.0)
	elif name_of == "slime":
		seed(5)
		for i in 9:
			toy.state = SlimePhysics.with_bubble(toy.state, Vector2(randf_range(-0.024, 0.024), randf_range(-0.044, 0.044)), randf_range(0.001, 0.0026), toy.spec)
		for i in int(pose.get("stir", 0)) * 90:
			var a := i / 90.0 * TAU
			toy.state = SlimePhysics.step(toy.state, {0: Vector2(sin(a) * 0.018, sin(a * 0.5 + 0.4) * 0.030)}, toy.spec, 1.0 / 60.0)
		for i in 0 if pose.has("held") else 60:
			toy.state = SlimePhysics.step(toy.state, {}, toy.spec, 1.0 / 60.0)
		for i in toy.state.bubbles.size():
			toy.state.bubbles[i].w = 1.0
	elif name_of == "lock":
		toy.state.code = PackedInt32Array([12, 28, 7])
		toy.state.dial = pose.dial * LockSpec.MARK
		toy.state.out = pose.get("out", 0.0)
		for i in pose.get("right", 0):
			toy.found[i] = 1.0
	elif name_of == "lighter":
		toy.state.angle = pose.get("open", 0.0)
		toy.state.flame = pose.get("lit", 0.0)
		toy.state.lit = pose.has("lit")
		toy.aim_camera(1.0)
		if pose.has("sparks"):
			toy.state.wheel_speed = -70.0
			toy.state.struck = 1.0
	elif name_of == "bowl":
		toy.state.level[0] = pose.sing
		toy.state.level[1] = pose.sing * 0.3
		toy.time = 1.3
		if pose.has("at"):
			toy.press(0, Vector2.from_angle(pose.at) * toy.spec.shown)
			toy.mallet_seen = 1.0
	elif name_of == "ferro":
		for i in roundi(pose.for * 90.0):
			toy.state = FerroPhysics.step(toy.state, pose.magnets, Vector2.ZERO, toy.spec, 1.0 / 90.0)
	elif name_of == "pen":
		toy.state.down = pose.get("down", 0.0)
	elif name_of == "sand":
		pass
	elif name_of == "balls":
		for i in 60 if pose.has("roll") else 0:
			toy.state = BallsPhysics.step(toy.state, pose.roll, {}, [], toy.spec, 1.0 / 60.0)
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


## Sand is made by moving fingers, a frame at a time.
func _draw(screen: Control, pose: Dictionary) -> void:
	var toy: RefCounted = screen._toy
	var frames := 90
	for i in frames + 1:
		var t := i / float(frames)
		var places := []
		match pose.draw:
			"rake":
				places = [Vector2(-0.018, 0.040 - 0.08 * t) + Vector2(0.008 * sin(t * 7.0), 0.0), Vector2(0.010, 0.040 - 0.08 * t) + Vector2(0.008 * sin(t * 7.0), 0.0)]
			"loops":
				places = [Vector2(sin(t * 19.0) * 0.019, 0.036 - 0.072 * t + 0.009 * cos(t * 19.0))]
			"cross":
				places = [Vector2(-0.022 + 0.044 * fmod(t * 4.0, 1.0), 0.03 - 0.02 * floorf(minf(t * 4.0, 3.0)) + 0.012 * fmod(t * 4.0, 1.0))]
		for id in places.size():
			if i == 0 or (pose.draw == "cross" and i % 23 == 0):
				toy.lift(id)
				toy.press(id, places[id])
			toy.move(id, places[id])
		toy.advance(1.0 / 60.0)
		screen._view.show_toy(toy, 1.0 / 60.0)
		await process_frame
	toy.let_go()
	for i in int(pose.get("shake", 0)) + 3:
		toy.strokes.clear()
		toy.loose = 1.0 if i < pose.get("shake", 0) else 0.0
		screen._view.show_toy(toy, 1.0 / 60.0)
		await process_frame
