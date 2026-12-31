class_name BoardInk
## The lines between a board's regions, drawn by BoardView: the joined
## style's ink (Storybook Paper), square or following a shape, and the gem
## style's gold borders. `grid` is the square the cells fill.


## Joined style: ink between regions, faint lines inside them, and an inked
## frame whose rounded inside edge also rounds the grid's corners.
static func draw(ci: CanvasItem, puzzle: Puzzle, theme: BoardTheme, grid: Rect2) -> void:
	var n := puzzle.size
	var size := grid.size.x / n
	var thick := _thickness(theme, size)
	var faint := Color(theme.line, theme.thin_alpha)
	if puzzle.is_shaped():
		_draw_shaped(ci, puzzle, theme, grid, thick, faint)
		return
	for cell in puzzle.cell_count():
		var row := puzzle.row_of(cell)
		var column := puzzle.column_of(cell)
		var at := grid.position + Vector2(column, row) * size
		if column < n - 1:
			var split := puzzle.region_of(cell) != puzzle.region_of(cell + 1)
			var w := thick if split else 1.0
			var grow := w / 2.0 if split else 0.0
			ci.draw_rect(Rect2(at.x + size - w / 2.0, at.y - grow, w, size + grow * 2.0), theme.line if split else faint)
		if row < n - 1:
			var split := puzzle.region_of(cell) != puzzle.region_of(cell + n)
			var w := thick if split else 1.0
			var grow := w / 2.0 if split else 0.0
			ci.draw_rect(Rect2(at.x - grow, at.y + size - w / 2.0, size + grow * 2.0, w), theme.line if split else faint)
	var frame := thick * 1.5
	outline(ci, grid.grow(frame - 1.0), frame * 3.0, ceilf(frame), theme.line)


## Gem style: thin gold lines along the region borders, in the gaps.
static func draw_gem_borders(ci: CanvasItem, puzzle: Puzzle, theme: BoardTheme, grid: Rect2) -> void:
	var n := puzzle.size
	var size := grid.size.x / n
	var w := _thickness(theme, size)
	var colour := Color(theme.trim, 0.95)
	for cell in puzzle.cell_count():
		if not puzzle.is_on(cell):
			continue
		var at := grid.position + Vector2(puzzle.column_of(cell), puzzle.row_of(cell)) * size
		var right := cell + 1 if puzzle.column_of(cell) < n - 1 else -1
		var below := cell + n if puzzle.row_of(cell) < n - 1 else -1
		if puzzle.is_on(right) and puzzle.region_of(right) != puzzle.region_of(cell):
			ci.draw_rect(Rect2(at.x + size - w / 2.0, at.y - w / 2.0, w, size + w), colour)
		if puzzle.is_on(below) and puzzle.region_of(below) != puzzle.region_of(cell):
			ci.draw_rect(Rect2(at.x - w / 2.0, at.y + size - w / 2.0, size + w, w), colour)


## A smooth rounded outline with an empty middle.
static func outline(ci: CanvasItem, rect: Rect2, radius: float, width: float, colour: Color) -> void:
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.set_corner_radius_all(int(radius))
	box.set_border_width_all(int(width))
	box.border_color = colour
	box.corner_detail = 10
	box.anti_aliasing = true
	ci.draw_style_box(box, rect)


static func _thickness(theme: BoardTheme, cell_size: float) -> float:
	return maxf(2.0, cell_size * theme.line_width)


## Ink on a shaped board: thin lines inside a region, thick ones between
## regions, and a thick outline wherever the board ends.
static func _draw_shaped(ci: CanvasItem, puzzle: Puzzle, theme: BoardTheme, grid: Rect2, thick: float, faint: Color) -> void:
	var n := puzzle.size
	var size := grid.size.x / n
	var edge := thick * 1.4
	var half := edge / 2.0
	for cell in puzzle.cell_count():
		if not puzzle.is_on(cell):
			continue
		var row := puzzle.row_of(cell)
		var column := puzzle.column_of(cell)
		var at := grid.position + Vector2(column, row) * size
		var right := cell + 1 if column < n - 1 else -1
		var below := cell + n if row < n - 1 else -1
		if puzzle.is_on(right):
			var split := puzzle.region_of(cell) != puzzle.region_of(right)
			var w := thick if split else 1.0
			ci.draw_rect(Rect2(at.x + size - w / 2.0, at.y, w, size), theme.line if split else faint)
		if puzzle.is_on(below):
			var split := puzzle.region_of(cell) != puzzle.region_of(below)
			var w := thick if split else 1.0
			ci.draw_rect(Rect2(at.x, at.y + size - w / 2.0, size, w), theme.line if split else faint)
		# The outline: every side that faces off the board.
		if not puzzle.is_on(cell - n if row > 0 else -1):
			ci.draw_rect(Rect2(at.x - half, at.y - half, size + edge, edge), theme.line)
		if not puzzle.is_on(below):
			ci.draw_rect(Rect2(at.x - half, at.y + size - half, size + edge, edge), theme.line)
		if not puzzle.is_on(cell - 1 if column > 0 else -1):
			ci.draw_rect(Rect2(at.x - half, at.y - half, edge, size + edge), theme.line)
		if not puzzle.is_on(right):
			ci.draw_rect(Rect2(at.x + size - half, at.y - half, edge, size + edge), theme.line)
