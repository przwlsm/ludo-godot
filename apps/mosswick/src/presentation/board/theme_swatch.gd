class_name ThemeSwatch
extends Button
## A small preview of a board theme for the Settings picker (spec §11): the
## tray, its pool and a 3×3 patch of tiles, with a glowing ring when chosen
## and a gold lock badge with the price while a premium theme isn't owned.

var board_theme: BoardTheme
var chosen := false:
	set(value):
		chosen = value
		queue_redraw()
## The price shown on a locked premium theme ("" when it can be used).
var locked_price := ""
## False in a preview that already names the theme.
var show_name := true


func _init(p_board_theme: BoardTheme, p_chosen: bool) -> void:
	board_theme = p_board_theme
	chosen = p_chosen
	flat = true
	focus_mode = Control.FOCUS_ACCESSIBILITY
	accessibility_name = "Board theme: %s" % board_theme.name
	custom_minimum_size = Vector2(150, 190)
	pressed.connect(UiFeedback.tap)


func _draw() -> void:
	var side := size.x - 16.0
	var tray := Rect2(Vector2(8, 8), Vector2(side, side))
	if board_theme.skin_texture("frame") != null:
		_draw_painted(tray)
		return
	if chosen:
		Smooth.rounded_rect(self, tray.grow(7), 26.0, Palette.GLOW)
	Smooth.rounded_rect(self, Rect2(tray.position + Vector2(0, 6), tray.size), 20.0, board_theme.tray_dark)
	Smooth.rounded_rect(self, tray, 20.0, board_theme.tray)
	var pool := tray.grow(-side * 0.08)
	Smooth.rounded_rect(self, pool, 14.0, board_theme.pool)
	var cell := pool.size.x / 3.0
	if board_theme.joined:
		_draw_joined(pool, cell)
		_draw_name()
		return
	if board_theme.is_gem():
		Smooth.rounded_rect(self, pool.grow(3), 16.0, Color(board_theme.trim, 0.9))
		Smooth.rounded_rect(self, pool, 14.0, board_theme.pool)
	for i in 9:
		var tile := Rect2(pool.position + Vector2(i % 3, i / 3) * cell + Vector2(4, 4), Vector2(cell - 8, cell - 10))
		var colour := board_theme.regions[(i * 3) % board_theme.regions.size()]
		Smooth.rounded_rect(self, Rect2(tile.position + Vector2(0, 4), tile.size), tile.size.x * board_theme.round, colour.darkened(0.28))
		Smooth.rounded_rect(self, tile, tile.size.x * board_theme.round, colour)
		if board_theme.is_gem():
			Smooth.rounded_rect(self, Rect2(tile.position + Vector2(3, 3), Vector2(tile.size.x - 6, tile.size.y * 0.3)), 4.0, Color(1, 1, 1, 0.3))
	_draw_name()
	if locked_price != "":
		_draw_lock()


## Joined themes preview as washed patches with ink between them.
func _draw_joined(pool: Rect2, cell: float) -> void:
	var patch := [0, 0, 1, 2, 0, 1, 2, 2, 1]
	for i in 9:
		var colour := board_theme.regions[(patch[i] * 3) % board_theme.regions.size()]
		draw_rect(Rect2(pool.position + Vector2(i % 3, floorf(i / 3.0)) * cell, Vector2(cell, cell)), Color(colour, board_theme.region_alpha))
	draw_line(pool.position + Vector2(cell * 2, 0), pool.position + Vector2(cell * 2, cell), board_theme.line, 3.0)
	draw_line(pool.position + Vector2(cell, cell), pool.position + Vector2(cell * 3, cell), board_theme.line, 3.0)
	draw_line(pool.position + Vector2(0, cell * 2), pool.position + Vector2(cell * 2, cell * 2), board_theme.line, 3.0)
	draw_line(pool.position + Vector2(cell, cell), pool.position + Vector2(cell, cell * 3), board_theme.line, 3.0)
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.set_border_width_all(4)
	box.set_corner_radius_all(10)
	box.border_color = board_theme.line
	draw_style_box(box, pool.grow(2))


func _draw_name() -> void:
	if not show_name:
		return
	var font := Fonts.body(700)
	var w := font.get_string_size(board_theme.name, HORIZONTAL_ALIGNMENT_LEFT, -1, Fonts.SMALL - 3).x
	draw_string(font, Vector2((size.x - w) / 2.0, size.y - 8), board_theme.name, HORIZONTAL_ALIGNMENT_LEFT, -1, Fonts.SMALL - 3, Palette.INK if chosen else Palette.INK_SOFT)


## A Painted Skin theme: its painted frame around a 3×3 patch of its glass tiles.
func _draw_painted(tray: Rect2) -> void:
	if chosen:
		Smooth.rounded_rect(self, tray.grow(7), 26.0, Palette.GLOW)
	var hole := Rect2(tray.position + board_theme.frame_hole.position * tray.size, board_theme.frame_hole.size * tray.size)
	Smooth.rounded_rect(self, hole, 8.0, board_theme.pool)
	var tile := board_theme.skin_texture("tile")
	var cell := hole.size.x / 3.0
	for i in 9:
		var colour := board_theme.regions[(i * 3) % board_theme.regions.size()]
		var face := Rect2(hole.position + Vector2(i % 3, floorf(i / 3.0)) * cell, Vector2(cell, cell)).grow(-cell * 0.05)
		if tile != null:
			draw_texture_rect(tile, face, false, colour.lightened(0.12))
		else:
			Smooth.rounded_rect(self, face, cell * 0.15, colour)
	draw_texture_rect(board_theme.skin_texture("frame"), tray, false)
	_draw_name()
	if locked_price != "":
		_draw_lock()


## A locked premium theme: a gold badge with a lock and its price.
func _draw_lock() -> void:
	var side := size.x - 16.0
	var badge := Rect2(Vector2(8 + side * 0.12, 8 + side * 0.32), Vector2(side * 0.76, side * 0.36))
	Smooth.rounded_rect(self, badge, badge.size.y / 2.0, Color(0.1, 0.06, 0.03, 0.72), 2.0, Color("#E8BE62"))
	var icon := badge.size.y * 0.56
	Glyph.draw(self, "lock", Rect2(badge.position + Vector2(badge.size.y * 0.24, (badge.size.y - icon) / 2.0), Vector2(icon, icon)), Color("#E8BE62"))
	var font := Fonts.body(800)
	var fs := int(badge.size.y * 0.4)
	draw_string(font, Vector2(badge.position.x + badge.size.y * 0.3 + icon, badge.get_center().y + fs * 0.36), locked_price, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
