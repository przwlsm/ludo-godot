class_name HowToPlay
extends PanelContainer
## The How to play guide: five short pages, each with a small example board
## that acts the rule out (pieces pop in, a rule break glows red, leaves go
## down), then Barnaby for hints. Opens by itself the first time a puzzle
## starts, and from the Help button any time after.

signal done

## The example: 5×5, one piece per unit. Solution (0,1) (1,3) (2,0) (3,2) (4,4).
const REGIONS := "aabbb" + "aabbe" + "cadde" + "ccdde" + "ccdee"
const SOLUTION := [1, 8, 10, 17, 24]
const COUNT_WORDS := ["no", "one", "two", "three"]

## Each page: a title, its text (%s = noun forms), and the steps the example
## board plays: [seconds to wait, {cell: CellState}, rule-break cells].
## A page with no steps shows Barnaby instead of the board.
var _pages: Array[Dictionary] = []
var _page := 0
var _run := 0

var _puzzle: Puzzle
var _board_theme: BoardTheme
var _pieces: PieceSet
var _board: BoardView
var _owl: Barnaby
var _title: Label
var _text: Label
var _dots: Control
var _back: CandyButton
var _next: CandyButton
var _timer: Timer


func _init(p_board_theme: BoardTheme, p_pieces: PieceSet, k := 1) -> void:
	_board_theme = p_board_theme
	_pieces = p_pieces
	_puzzle = _example()
	_pages = _script(p_pieces.noun, p_pieces.plural, COUNT_WORDS[clampi(k, 0, COUNT_WORDS.size() - 1)])
	add_theme_stylebox_override("panel", Card.cream(30))
	mouse_filter = Control.MOUSE_FILTER_STOP
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	add_child(column)
	var top := HBoxContainer.new()
	var ribbon := Ribbon.new("How to play", Tones.LEAF, 88, Fonts.TITLE - 6)
	ribbon.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(ribbon)
	var close := RoundButton.new("close", Tones.BERRY, 80, "", "Close guide")
	close.pressed.connect(func() -> void: done.emit())
	top.add_child(close)
	column.add_child(top)
	ready.connect(ribbon.unfurl.bind(0.1))
	column.add_child(_build_stage())
	_title = UiTheme.label("", Fonts.HEADING, Palette.INK, true, 700)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_title)
	_text = UiTheme.label("", Fonts.BODY, Palette.INK_SOFT, false, 600)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.y = Fonts.BODY * 4.2  # three lines, so pages don't jump
	_text.accessibility_live = AccessibilityServer.LIVE_POLITE
	column.add_child(_text)
	_dots = Control.new()
	_dots.custom_minimum_size = Vector2(0, 22)
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots.draw.connect(_draw_dots)
	column.add_child(_dots)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	column.add_child(buttons)
	_back = CandyButton.new("Skip", Tones.PEACH, "", 96)
	_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_back.pressed.connect(_go_back)
	buttons.add_child(_back)
	_next = CandyButton.new("Next", Tones.FOREST, "arrow", 96)
	_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next.pressed.connect(_go_next)
	buttons.add_child(_next)
	ready.connect(_show_page.bind(0))


func _build_stage() -> Control:
	var stage := CenterContainer.new()
	stage.custom_minimum_size = Vector2(0, 420)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board = BoardView.new()
	_board.custom_minimum_size = Vector2(420, 420)
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE  # an example, not a game
	_board.feedback = false
	_board.accessibility_name = "Example board"
	stage.add_child(_board)
	_owl = Barnaby.new(260)
	stage.add_child(_owl)
	return stage


# ---------- pages ----------

func _go_back() -> void:
	if _page == 0:
		done.emit()
	else:
		_show_page(_page - 1)


func _go_next() -> void:
	if _page >= _pages.size() - 1:
		done.emit()
	else:
		_show_page(_page + 1)


func _show_page(index: int) -> void:
	_page = clampi(index, 0, _pages.size() - 1)
	var page := _pages[_page]
	_title.text = page.title
	_text.text = page.text
	_back.set_label("Skip" if _page == 0 else "Back")
	var last := _page == _pages.size() - 1
	_next.set_label("Let's play!" if last else "Next")
	_dots.queue_redraw()
	var steps: Array = page.steps
	_board.visible = not steps.is_empty()
	_owl.visible = steps.is_empty()
	if steps.is_empty():
		_run += 1
		_owl.talk()
	else:
		_play(steps)


## Plays a page's steps on the example board, then starts over after a pause.
## A newer page bumps `_run`, which ends this loop at its next wait.
func _play(steps: Array) -> void:
	_run += 1
	var run := _run
	while true:
		_board.setup(_puzzle, _board_theme, _pieces)
		for step: Array in steps:
			_timer.start(step[0])
			await _timer.timeout
			if run != _run:
				return
			_apply(step[1], step[2])
		_timer.start(2.4)
		await _timer.timeout
		if run != _run:
			return


func _apply(changes: Dictionary, conflicts: Array) -> void:
	if not changes.is_empty():
		var cells := PackedInt32Array(changes.keys())
		_board.show_state(_board.state.with_cells(changes), cells)
	_board.show_conflicts(PackedInt32Array(conflicts))


func _draw_dots() -> void:
	var gap := 30.0
	var start := _dots.size.x / 2.0 - gap * (_pages.size() - 1) / 2.0
	for i in _pages.size():
		var at := Vector2(start + gap * i, _dots.size.y / 2.0)
		if i == _page:
			Smooth.rounded_rect(_dots, Rect2(at - Vector2(16, 7), Vector2(32, 14)), 7.0, Palette.FOREST)
		else:
			Smooth.circle(_dots, at, 6.0, Palette.CARD_LINE)


func _example() -> Puzzle:
	var regions := PackedInt32Array()
	for i in REGIONS.length():
		regions.append(REGIONS.unicode_at(i) - 97)
	return Puzzle.new(5, 1, regions, PackedInt32Array(SOLUTION))


func _script(noun: String, plural: String, count: String) -> Array[Dictionary]:
	const P := CellState.PIECE
	const M := CellState.MARK
	const E := CellState.EMPTY
	var solve := []
	for cell: int in SOLUTION:
		solve.append([0.7, {cell: P}, []])
	return [
		{
			"title": "Fill every line and patch",
			"text": ("Place one %s in every row, every column and every coloured patch." % noun) if count == "one" else ("This garden needs %s %s in every row, every column and every patch. The example shows one each; the rules are the same." % [count, plural]),
			"steps": solve,
		},
		{
			"title": "%s never touch" % plural.capitalize(),
			"text": "Not side by side, and not even corner to corner. %s that break a rule glow red." % plural.capitalize(),
			"steps": [
				[0.7, {10: P}, []],
				[0.8, {16: P}, [10, 16]],
				[1.6, {16: E}, []],
				[0.5, {17: P}, []],
			],
		},
		{
			"title": "Leaves are your notes",
			"text": "Tap a tile once for a leaf: no %s there. Tap again for a %s, once more to clear. Drag to lay many leaves." % [noun, noun],
			"steps": [
				[0.8, {6: M}, []],
				[1.0, {6: P}, []],
				[1.0, {6: E}, []],
				[0.9, {20: M}, []],
				[0.15, {21: M}, []],
				[0.15, {22: M}, []],
				[0.15, {23: M}, []],
			],
		},
		{
			"title": "One spot left? It's there",
			"text": "When leaves cover all but one tile of a row, column or patch, the %s must go in that tile." % noun,
			"steps": [
				[0.6, {9: M}, []],
				[0.3, {14: M}, []],
				[0.3, {19: M}, []],
				[0.3, {23: M}, []],
				[0.9, {24: P}, []],
			],
		},
		{
			"title": "Stuck? Ask Barnaby",
			"text": "Tap the lamp for a hint. Barnaby lights up the next step and tells you why. Each hint uses one lamp.",
			"steps": [],
		},
	]
