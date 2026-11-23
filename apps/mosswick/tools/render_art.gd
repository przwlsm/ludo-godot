extends Node
## Renders the app icons, the boot splash and the store feature graphic from
## the red panda layers and the board style, so store art always matches the
## game:
##   godot --path . --position -9000,-9000 --audio-driver Dummy res://tools/render_art.tscn
## Writes assets/icon/*.png (loaded by the game and the export) and
## docs/store/feature_graphic.png (uploaded to Play Console by hand).

const TEAL := Color("#2B8A94")
const TEAL_DARK := Color("#1B5C63")
const POOL := Color("#BFE0E5")
const TILES := [Color("#2EC4B6"), Color("#FF9478"), Color("#F7B267"), Color("#4CAF7D"), Color("#A99BE8"), Color("#0EA5E9")]

var _pandas: PieceSet


func _ready() -> void:
	_pandas = PieceSet.from_dict(Catalog.read_json("res://data/piece_sets/red_panda.json"))
	if _pandas == null:
		push_error("Red panda piece set did not load")
		get_tree().quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/icon"))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/store"))
	var icon := await _render(Vector2i(512, 512), _paint_icon, false)
	_save(icon, "res://assets/icon/play_store_512.png")
	var small := icon.duplicate()
	small.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	_save(small, "res://assets/icon/icon_192.png")
	_save(await _render(Vector2i(432, 432), _paint_background, false), "res://assets/icon/background.png")
	var foreground := await _render(Vector2i(432, 432), _paint_foreground, true)
	_save(foreground, "res://assets/icon/foreground.png")
	_save(_silhouette(foreground), "res://assets/icon/monochrome.png")
	_save(await _render(Vector2i(512, 512), _paint_splash, true), "res://assets/icon/splash.png")
	_save(await _render(Vector2i(1024, 500), _paint_feature, false), "res://docs/store/feature_graphic.png")
	get_tree().quit()


# ---------- painters ----------

func _paint_icon(ci: Control) -> void:
	var s := ci.size.x
	ci.draw_rect(Rect2(Vector2.ZERO, ci.size), TEAL)
	Smooth.circle(ci, Vector2(s * 0.5, s * 0.56), s * 0.4, POOL)
	_tile(ci, Rect2(Vector2(s * 0.2, s * 0.5), Vector2(s * 0.6, s * 0.3)), TILES[2])
	_panda(ci, Rect2(Vector2(s * 0.14, s * 0.1), Vector2(s * 0.72, s * 0.72)), "yay")


func _paint_background(ci: Control) -> void:
	var s := ci.size.x
	ci.draw_rect(Rect2(Vector2.ZERO, ci.size), TEAL)
	var cell := s / 6.0
	for y in 6:
		for x in 6:
			Smooth.rounded_rect(ci, Rect2(Vector2(x, y) * cell + Vector2(6, 6), Vector2(cell - 12, cell - 12)), cell * 0.25, Color(POOL, 0.12))


func _paint_foreground(ci: Control) -> void:
	# Adaptive icons crop to the middle 66%: keep the panda inside it.
	var s := ci.size.x
	Smooth.circle(ci, Vector2(s * 0.5, s * 0.55), s * 0.27, POOL)
	_panda(ci, Rect2(Vector2(s * 0.25, s * 0.2), Vector2(s * 0.5, s * 0.5)), "yay")


func _paint_splash(ci: Control) -> void:
	var s := ci.size.x
	_panda(ci, Rect2(Vector2(s * 0.22, s * 0.05), Vector2(s * 0.56, s * 0.56)), "hi")
	_title(ci, "Mosswick", Vector2(s * 0.5, s * 0.8), 96, TEAL_DARK)
	_title(ci, "PUZZLE VILLAGE", Vector2(s * 0.5, s * 0.93), 40, Color("#8B4A2B"))


func _paint_feature(ci: Control) -> void:
	var w := ci.size.x
	var h := ci.size.y
	ci.draw_rect(Rect2(Vector2.ZERO, ci.size), Color("#FFF6EF"))
	Smooth.circle(ci, Vector2(w * 0.78, h * 0.5), h * 0.62, Color("#F8E6D8"))
	_title(ci, "Mosswick", Vector2(w * 0.29, h * 0.42), 120, TEAL_DARK)
	_title(ci, "PUZZLE VILLAGE", Vector2(w * 0.29, h * 0.6), 44, Color("#8B4A2B"))
	_title(ci, "Calm logic puzzles with red pandas", Vector2(w * 0.29, h * 0.75), 30, Color("#7A5C4E"), 600)
	var tray := Rect2(Vector2(w * 0.58, h * 0.1), Vector2(h * 0.8, h * 0.8))
	Smooth.rounded_rect(ci, Rect2(tray.position + Vector2(0, 10), tray.size), 40, TEAL_DARK)
	Smooth.rounded_rect(ci, tray, 40, TEAL)
	var pool := tray.grow(-22)
	Smooth.rounded_rect(ci, pool, 28, POOL)
	# A real 5×5 solution: one panda per row and column, none touching.
	var cell := (pool.size.x - 20) / 5.0
	for i in 25:
		var tile := Rect2(pool.position + Vector2(10, 10) + Vector2(i % 5, i / 5) * cell + Vector2(4, 4), Vector2(cell - 8, cell - 12))
		_tile(ci, tile, TILES[(i % 5 + (i / 5) * 2) % TILES.size()])
	for i: int in [0, 7, 14, 16, 23]:
		var tile := Rect2(pool.position + Vector2(10, 10) + Vector2(i % 5, i / 5) * cell, Vector2(cell, cell))
		_panda(ci, tile, "yay" if i == 14 else "calm")


# ---------- helpers ----------

func _panda(ci: Control, rect: Rect2, mood: String) -> void:
	if _pandas.tail != null:
		ci.draw_texture_rect(_pandas.tail, rect, false)
	ci.draw_texture_rect(_pandas.body, rect, false)
	ci.draw_texture_rect(_pandas.face(mood), rect, false)
	var scarf := _pandas.accessory("village")
	if scarf != null:
		ci.draw_texture_rect(scarf, rect, false)


func _tile(ci: Control, rect: Rect2, colour: Color) -> void:
	var r := rect.size.x * 0.28
	Smooth.rounded_rect(ci, Rect2(rect.position + Vector2(0, rect.size.y * 0.12), rect.size), r, colour.darkened(0.28))
	Smooth.rounded_rect(ci, rect, r, colour)
	Smooth.rounded_rect(ci, Rect2(rect.position + Vector2(rect.size.x * 0.16, rect.size.y * 0.08), Vector2(rect.size.x * 0.68, rect.size.y * 0.18)), rect.size.y * 0.09, Color(1, 1, 1, 0.26))


func _title(ci: Control, text: String, center: Vector2, size: int, color: Color, weight := 700) -> void:
	var font := Fonts.display(weight)
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string(font, Vector2(center.x - w / 2.0, center.y + size * 0.35), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _silhouette(image: Image) -> Image:
	var out := image.duplicate()
	for y in out.get_height():
		for x in out.get_width():
			var a: float = out.get_pixel(x, y).a
			out.set_pixel(x, y, Color(1, 1, 1, a))
	return out


func _render(size: Vector2i, painter: Callable, transparent: bool) -> Image:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.transparent_bg = transparent
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var canvas := _Canvas.new()
	canvas.painter = painter
	canvas.size = Vector2(size)
	viewport.add_child(canvas)
	add_child(viewport)
	for i in 3:
		await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	return image


func _save(image: Image, path: String) -> void:
	var error := image.save_png(ProjectSettings.globalize_path(path))
	print("%s %s" % ["wrote" if error == OK else "FAILED", path])


class _Canvas extends Control:
	var painter: Callable

	func _draw() -> void:
		painter.call(self)
