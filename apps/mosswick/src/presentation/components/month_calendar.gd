class_name MonthCalendar
extends PanelContainer
## The daily calendar card (Figma "Daily Puzzle Calendar"): this month's grid,
## built from the real date, Monday first. Solved days carry a leaf, frozen
## days a snowflake, today is green; days still to come are faint.

const WEEKDAYS := ["M", "T", "W", "T", "F", "S", "S"]
const MONTHS := ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
const CELL := 78.0


func _init(today: int) -> void:
	add_theme_stylebox_override("panel", Card.cream(24))
	var date := DailyPuzzles.date_of(today)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	add_child(column)
	var top := HBoxContainer.new()
	var title := UiTheme.label("%s %d" % [MONTHS[date.month - 1], date.year], Fonts.HEADING, Palette.INK, true, 700)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	top.add_child(Chip.new("Day %d" % date.day, "", Palette.LEAF.lightened(0.6), Palette.FOREST, Fonts.TINY))
	column.add_child(top)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(grid)
	for weekday: String in WEEKDAYS:
		var label := UiTheme.label(weekday, Fonts.TINY, Palette.INK_SOFT, false, 800)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size = Vector2(CELL, 0)
		grid.add_child(label)
	var first := DailyPuzzles.day_of(date.year, date.month, 1)
	var lead: int = (int(DailyPuzzles.date_of(first).weekday) + 6) % 7  # Monday = 0
	for i in lead:
		grid.add_child(_blank())
	var day := first
	while DailyPuzzles.date_of(day).month == date.month:
		grid.add_child(DayCell.new(DailyPuzzles.date_of(day).day, _state(day, today)))
		day += 1


func _state(day: int, today: int) -> int:
	if App.daily.is_solved(day):
		return DayCell.SOLVED
	if App.daily.is_frozen(day):
		return DayCell.FROZEN
	if day == today:
		return DayCell.TODAY
	return DayCell.FUTURE if day > today else DayCell.MISSED


func _blank() -> Control:
	var blank := Control.new()
	blank.custom_minimum_size = Vector2(CELL, CELL)
	blank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return blank


## One day square.
class DayCell:
	extends Control

	enum { SOLVED, FROZEN, TODAY, FUTURE, MISSED }

	var number: int
	var state: int

	func _init(p_number: int, p_state: int) -> void:
		number = p_number
		state = p_state
		custom_minimum_size = Vector2(MonthCalendar.CELL, MonthCalendar.CELL)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		accessibility_name = "%d, %s" % [number, ["solved", "frozen", "today", "to come", "missed"][state]]

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		var text_color := Palette.INK_SOFT
		match state:
			SOLVED:
				Smooth.rounded_rect(self, rect, 16, Palette.CARD_PEACH)
				Glyph.draw(self, "leaf", Rect2(Vector2(size.x * 0.3, size.y * 0.5), Vector2(size.x, size.y) * 0.4), Palette.LEAF_DARK)
			FROZEN:
				Smooth.rounded_rect(self, rect, 16, Palette.SKY.lightened(0.7))
				Glyph.draw(self, "snow", Rect2(Vector2(size.x * 0.3, size.y * 0.5), Vector2(size.x, size.y) * 0.4), Palette.SKY_DARK)
			TODAY:
				Smooth.rounded_rect(self, Rect2(Vector2(0, 5), size), 16, Palette.LEAF_DARK)
				Smooth.rounded_rect(self, rect, 16, Palette.LEAF)
				text_color = Color.WHITE
				Glyph.draw(self, "play", Rect2(Vector2(size.x * 0.36, size.y * 0.56), Vector2(size.x, size.y) * 0.28), Color.WHITE)
			FUTURE:
				Smooth.rounded_rect(self, rect, 16, Color(Palette.CARD_WARM, 0.5))
				text_color = Palette.INK_FAINT
			MISSED:
				Smooth.rounded_rect(self, rect, 16, Palette.CARD_WARM)
		var font := Fonts.body(800)
		var fs := 24
		var text := str(number)
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var y := size.y * 0.42 if state != FUTURE and state != MISSED else size.y * 0.5 + fs * 0.36
		draw_string(font, Vector2((size.x - w) / 2.0, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, text_color)
