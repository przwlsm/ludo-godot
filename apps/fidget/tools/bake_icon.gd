extends SceneTree
## Draws the app icon from the spinner itself:
##   godot --path . --audio-driver Dummy --position 5000,5000 -s res://tools/bake_icon.gd

const OUT := "res://assets/icon/"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size_changed.disconnect(root.get_node("App")._fit_window)
	root.content_scale_factor = 1.0
	# The adaptive icon is masked: only its middle two thirds are sure to show.
	for shot: Array in [["play_store_512", 512, 0.40], ["icon_192", 192, 0.42], ["foreground", 432, 0.27]]:
		var wide: int = shot[1]
		var port := SubViewport.new()
		port.size = Vector2i(wide, wide) * 2
		port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(port)
		port.add_child(_spinner(Vector2(port.size), 0.03, shot[2]))
		for i in 4:
			await process_frame
		var image := port.get_texture().get_image()
		image.resize(wide, wide, Image.INTERPOLATE_LANCZOS)
		image.convert(Image.FORMAT_RGB8)
		image.save_png(OUT + shot[0] + ".png")
		port.free()
	await _bake_launch()
	var flat := Image.create_empty(432, 432, false, Image.FORMAT_RGB8)
	flat.fill(Color("2b2826"))
	flat.save_png(OUT + "background.png")
	var mono := Image.create_empty(432, 432, false, Image.FORMAT_RGBA8)
	for y in 432:
		for x in 432:
			var p := Vector2(x - 216.0, 229.0 - y) / (432.0 * 0.27 / 0.92)
			var solid := -SpinnerShape.outline(p)
			for k in 3:
				solid = minf(solid, p.distance_to(Vector2.from_angle(PI / 2.0 + k * TAU / 3.0) * SpinnerShape.LOBE_AT) - 0.15)
			solid = minf(solid, maxf(p.length() - 0.32, 0.22 - p.length()))
			mono.set_pixel(x, y, Color(1, 1, 1, clampf(solid * 120.0 + 0.5, 0.0, 1.0)))
	mono.save_png(OUT + "monochrome.png")
	print("icons done")
	quit()


func _spinner(area: Vector2, down: float, big: float) -> SpinnerView:
	var toy := SpinnerToy.new(MotionSensor.new(), ToySound.new(), ToyHaptics.new())
	toy.dark = 0.45
	var view := SpinnerView.new()
	view.size = area
	view.wear({"body": "#D3D7DE", "ring": "#E8EAF0", "glow": "#FF9A4D", "metal": 1.0, "rough": 0.13, "brushed": 0.3})
	view.place(area * 0.5 + Vector2(0.0, area.y * down), area.x * big / LaunchPicture.ARM, 1.0)
	view.show_toy(toy, 0.016)
	return view


## The picture the engine shows while it starts: the icon's spinner where the
## phone's own launch screen had it, fading into one flat colour all round.
func _bake_launch() -> void:
	var wide := 720
	var port := SubViewport.new()
	port.size = Vector2i(wide, wide)
	port.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(port)
	port.add_child(_spinner(Vector2(port.size), LaunchPicture.DOWN, LaunchPicture.SIZE))
	for i in 4:
		await process_frame
	var image := port.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var flat: Color = ProjectSettings.get_setting("application/boot_splash/bg_color")
	var middle := Vector2.ONE * wide * 0.5
	for y in wide:
		for x in wide:
			var far := Vector2(x, y).distance_to(middle) / wide
			if far > 0.2:
				image.set_pixel(x, y, image.get_pixel(x, y).lerp(flat, smoothstep(0.2, 0.36, far)))
	image.save_png(LaunchPicture.PATH)
	port.free()
