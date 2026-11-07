extends SceneTree
## Renders the app icon set from the Royal Road emblem (the gold throne arch
## with its "R" and a crown, on emerald):
##   assets/icon/background.png   adaptive icon background (432 px)
##   assets/icon/foreground.png   adaptive icon foreground (432 px, emblem in the safe zone)
##   assets/icon/monochrome.png   themed-icon layer (432 px, white emblem)
##   assets/icon/icon_192.png     legacy launcher icon
##   assets/icon/play_store_512.png  the Play Store listing icon
##   assets/icon/splash.png       boot splash logo (transparent)
## Run: godot --path . --script res://tools/render_icon.gd

const OUT := "res://assets/icon/"
const EMERALD_TOP := Color("#2f6047")
const EMERALD_BOTTOM := Color("#0f2419")
const GOLD := Color("#efc45a")
const GOLD_DEEP := Color("#b88a26")

var _jobs := [
	["background.png", 432, "background"],
	["foreground.png", 432, "foreground"],
	["monochrome.png", 432, "monochrome"],
	["icon_192.png", 192, "full"],
	["play_store_512.png", 512, "full"],
	["splash.png", 320, "splash"],
]
var _index := -1
var _frames := 0
var _viewport: SubViewport


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))


func _process(_delta: float) -> bool:
	if _viewport != null:
		_frames += 1
		if _frames < 3:
			return false
		var image := _viewport.get_texture().get_image()
		image.save_png(ProjectSettings.globalize_path(OUT + _jobs[_index][0]))
		print("saved ", _jobs[_index][0])
		_viewport.queue_free()
		_viewport = null
	_index += 1
	if _index >= _jobs.size():
		return true
	var job: Array = _jobs[_index]
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(job[1], job[1])
	_viewport.transparent_bg = true
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var canvas := Control.new()
	canvas.size = Vector2(job[1], job[1])
	var kind: String = job[2]
	canvas.draw.connect(func() -> void: _paint(canvas, float(job[1]), kind))
	_viewport.add_child(canvas)
	root.add_child(_viewport)
	_frames = 0
	return false


func _paint(ci: Control, side: float, kind: String) -> void:
	if kind in ["background", "full"]:
		_background(ci, side)
	match kind:
		"foreground", "full":
			# The adaptive safe zone is the middle 66%; keep the emblem inside it.
			_emblem(ci, side, 0.5 if kind == "foreground" else 0.62, false)
		"monochrome":
			_emblem(ci, side, 0.5, true)
		"splash":
			_emblem(ci, side, 0.86, false)


func _background(ci: Control, side: float) -> void:
	var bands := 64
	for i in bands:
		var t := float(i) / bands
		ci.draw_rect(Rect2(0, side * t, side, side / bands + 1.0), EMERALD_TOP.lerp(EMERALD_BOTTOM, t))
	Textures.draw_at(ci, Textures.soft(), Vector2(side * 0.5, side * 0.42), side * 0.55, Color(0.6, 0.95, 0.7, 0.22))
	for i in 3:
		Smooth.ring(ci, Vector2(side * 0.5, side * 0.5), side * (0.3 + 0.1 * i), maxf(1.0, side * 0.004), Color(1, 1, 1, 0.07 - i * 0.02))


## The throne arch with its R and a crown above, filling `scale` of the side.
func _emblem(ci: Control, side: float, scale: float, mono: bool) -> void:
	var height := side * scale
	var crown_h := height * 0.24
	var arch_h := height - crown_h * 0.75
	var arch_w := arch_h / 1.35
	var top := (side - height) / 2.0
	var arch := Rect2(Vector2((side - arch_w) / 2.0, top + crown_h * 0.75), Vector2(arch_w, arch_h))
	if mono:
		var outline := _arch_points(arch.grow(-arch_w * 0.045))
		outline.append(outline[0])
		ci.draw_polyline(outline, Color.WHITE, arch_w * 0.09, true)
		var font := UiTheme.display_font()
		_text(ci, "R", arch.get_center() + Vector2(0, arch_h * 0.06), int(arch_w * 0.52), Color.WHITE, font)
		Icon.paint(ci, "crown", Rect2(Vector2(side / 2.0 - crown_h * 0.75, top), Vector2(crown_h * 1.5, crown_h * 1.1)), Color.WHITE)
		return
	Textures.draw_at(ci, Textures.soft(), arch.get_center() + Vector2(0, arch_h * 0.08), Vector2(arch_w * 0.75, arch_h * 0.62), Color(0, 0, 0, 0.35))
	_arch_shape(ci, Rect2(arch.position + Vector2(0, arch_w * 0.04), arch.size), GOLD_DEEP)
	_arch_shape(ci, arch, GOLD)
	_arch_shape(ci, arch.grow(-arch_w * 0.08), Color("#1f4a34"))
	Textures.draw_at(ci, Textures.soft(), arch.get_center() - Vector2(0, arch_h * 0.08), arch_w * 0.42, Color(1, 0.85, 0.4, 0.3))
	var font := UiTheme.display_font()
	_text(ci, "R", arch.get_center() + Vector2(arch_w * 0.02, arch_h * 0.08), int(arch_w * 0.55), GOLD_DEEP, font)
	_text(ci, "R", arch.get_center() + Vector2(0, arch_h * 0.06), int(arch_w * 0.55), GOLD, font)
	var crown := Rect2(Vector2(side / 2.0 - crown_h * 0.75, top), Vector2(crown_h * 1.5, crown_h * 1.1))
	Icon.paint(ci, "crown", Rect2(crown.position + Vector2(0, crown_h * 0.06), crown.size), GOLD_DEEP)
	Icon.paint(ci, "crown", crown, GOLD)


## `text` centred on `center` in `font` at `size`.
func _text(ci: Control, text: String, center: Vector2, size: int, color: Color, font: Font) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var ascent := font.get_ascent(size)
	var descent := font.get_descent(size)
	ci.draw_string(font, Vector2(center.x - width / 2.0, center.y + (ascent - descent) / 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## A rectangle whose top is a half circle (the arch outline).
func _arch_shape(ci: Control, rect: Rect2, color: Color) -> void:
	Smooth.polygon(ci, _arch_points(rect), color)


func _arch_points(rect: Rect2) -> PackedVector2Array:
	var r := rect.size.x / 2.0
	var points := PackedVector2Array()
	var c := Vector2(rect.get_center().x, rect.position.y + r)
	for i in 33:
		var a := PI + PI * i / 32.0
		points.append(c + Vector2(cos(a), sin(a)) * r)
	var corner := minf(r * 0.3, rect.size.x * 0.12)
	points.append(Vector2(rect.end.x, rect.end.y - corner))
	points.append(Vector2(rect.end.x - corner, rect.end.y))
	points.append(Vector2(rect.position.x + corner, rect.end.y))
	points.append(Vector2(rect.position.x, rect.end.y - corner))
	return points
