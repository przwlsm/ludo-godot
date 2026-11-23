class_name ThemeSwatch
extends Button
## A small preview of a board theme for the Settings picker (spec §11): the
## tray, its pool and a 3×3 patch of tiles, with a glowing ring when chosen.

var board_theme: BoardTheme
var chosen := false:
	set(value):
		chosen = value
		queue_redraw()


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
	for i in 9:
		var tile := Rect2(pool.position + Vector2(i % 3, i / 3) * cell + Vector2(4, 4), Vector2(cell - 8, cell - 10))
		var colour := board_theme.regions[(i * 3) % board_theme.regions.size()]
		Smooth.rounded_rect(self, Rect2(tile.position + Vector2(0, 4), tile.size), tile.size.x * board_theme.round, colour.darkened(0.28))
		Smooth.rounded_rect(self, tile, tile.size.x * board_theme.round, colour)
	_draw_name()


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
	var font := Fonts.body(700)
	var w := font.get_string_size(board_theme.name, HORIZONTAL_ALIGNMENT_LEFT, -1, Fonts.SMALL - 3).x
	draw_string(font, Vector2((size.x - w) / 2.0, size.y - 8), board_theme.name, HORIZONTAL_ALIGNMENT_LEFT, -1, Fonts.SMALL - 3, Palette.INK if chosen else Palette.INK_SOFT)
