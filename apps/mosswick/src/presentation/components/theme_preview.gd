class_name ThemePreview
extends Control
## A full-screen look at a board theme before buying it: the theme's living
## backdrop, its frame and tiles on a sample puzzle with a few mosscaps and
## leaves already down, everything moving as it would in play, plus what it
## is and the same Buy / Use / In use button as its Market tile. The sample
## board can't be played, and nothing here changes the chosen theme. Taps go
## out as signals.

signal buy
signal use
signal closed

## The sample: a mid-sized Village level, so tiles, borders and frame all show.
const SAMPLE_LEVEL := 22

var _theme: BoardTheme
var _price := ""
var _button: CandyButton
var _closing := false


## `info` is the theme's shelf item, or null for a free theme.
func _init(theme: BoardTheme, info: ProductInfo) -> void:
	_theme = theme
	_price = info.price if info != null else ""
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP  # nothing behind it takes a tap
	var night := theme.is_night()
	var backdrop := Scenes.for_theme(theme)
	if backdrop == null:
		var page := ColorRect.new()
		page.color = Palette.PAGE
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.mouse_filter = Control.MOUSE_FILTER_IGNORE
		backdrop = page
	add_child(backdrop)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, int(Palette.GUTTER))
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	margin.add_child(column)
	column.add_child(_top(info, night))
	var board := BoardView.new()
	board.size_flags_vertical = Control.SIZE_EXPAND_FILL
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE  # a look, not a game
	board.feedback = false
	column.add_child(board)
	_show_sample(board)
	var about := UiTheme.label(info.detail if info != null and info.detail != "" else theme.detail, Fonts.SMALL, Palette.NIGHT_INK if night else Palette.INK_SOFT, false, 600)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if night:
		about.add_theme_constant_override("outline_size", 6)
		about.add_theme_color_override("font_outline_color", Color(0.0, 0.05, 0.06, 0.75))
	column.add_child(about)
	_button = CandyButton.new("", Tones.HONEY, "", 100)
	_button.pressed.connect(_on_pressed)
	column.add_child(_button)
	refresh()


func _ready() -> void:
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.25)


## Shows the price, Use or In use, from what App says now.
func refresh() -> void:
	var owned := App.can_use_theme(_theme)
	var in_use := owned and App.board_theme() == _theme
	if in_use:
		_button.set_label("In use")
		_button.tone = Tones.PEACH
		_button.disabled = true
	elif owned:
		_button.set_label("Use this theme")
		_button.tone = Tones.FOREST
		_button.disabled = false
	else:
		_button.set_label("Buy · %s" % _price)
		_button.tone = Tones.HONEY
		_button.disabled = false
		_button.attract()


func close() -> void:
	if _closing:
		return
	_closing = true
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, 0.18)
	fade.tween_callback(func() -> void:
		closed.emit()
		queue_free())


func _on_pressed() -> void:
	if App.can_use_theme(_theme):
		use.emit()
	else:
		buy.emit()


func _top(info: ProductInfo, night: bool) -> HBoxContainer:
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	var back := RoundButton.new("close", Tones.GLASS if night else Tones.CREAM, 84, "", "Close the preview")
	if night:
		back.skin = _theme.skin_texture("button")
	back.pressed.connect(close)
	top.add_child(back)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	titles.add_theme_constant_override("separation", -4)
	var heading := UiTheme.label(info.title if info != null else _theme.name, Fonts.TITLE - 6, Palette.NIGHT_INK if night else Palette.INK, true, 700)
	heading.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	titles.add_child(heading)
	titles.add_child(UiTheme.label("Theme preview", Fonts.SMALL, Palette.GOLD_TRIM if night else Palette.ACCENT, false, 700))
	top.add_child(titles)
	return top


## A sample puzzle with three mosscaps placed and leaves around the first.
func _show_sample(board: BoardView) -> void:
	var campaign := App.campaign
	var puzzle := campaign.puzzle(clampi(SAMPLE_LEVEL, 0, campaign.level_count() - 1))
	if puzzle == null:
		return
	board.setup(puzzle, _theme, App.piece_set(), "village")
	var changes := {}
	for cell in puzzle.solution.slice(0, 3):
		changes[cell] = CellState.PIECE
	var first := puzzle.solution[0]
	for dr: int in [-1, 0, 1]:
		for dc: int in [-1, 0, 1]:
			var row := puzzle.row_of(first) + dr
			var col := puzzle.column_of(first) + dc
			if row >= 0 and col >= 0 and row < puzzle.size and col < puzzle.size:
				var cell := puzzle.index(row, col)
				if puzzle.is_on(cell) and not changes.has(cell):
					changes[cell] = CellState.MARK
	board.show_state(BoardState.new(puzzle).with_cells(changes), PackedInt32Array(changes.keys()))
