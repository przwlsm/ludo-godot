class_name TechniquePage
extends PanelContainer
## One page of Barnaby's book: the board the technique was learned on, with
## the hint glowing on it again, and what the technique teaches. The hint is
## found again on a worker thread (the same board gives the same hint).

signal done

var _board: BoardView
var _caption: Label


func _init(id: String) -> void:
	add_theme_stylebox_override("panel", Card.cream(30))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	add_child(column)
	column.add_child(Ribbon.new(TechniqueBook.title_of(id), Tones.HONEY, 92, Fonts.TITLE - 6))
	var plural := App.piece_set().plural if App.piece_set() != null else "pieces"
	var lesson := UiTheme.label(TechniqueBook.text_of(id, plural), Fonts.BODY, Palette.INK, false, 600)
	lesson.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(lesson)
	var example := App.techniques.example(id)
	if example != null:
		_board = BoardView.new()
		_board.feedback = false
		_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_board.custom_minimum_size = Vector2(0, 620)
		column.add_child(_board)
		_board.setup(example.puzzle, App.board_theme(), App.piece_set(), App.outfit_for("village"))
		var filled := PackedInt32Array()
		for cell in example.puzzle.cell_count():
			if example.at(cell) != CellState.EMPTY:
				filled.append(cell)
		_board.show_state(example, filled)  # quietly: feedback is off
		_caption = UiTheme.label("Barnaby is finding the spot...", Fonts.SMALL, Palette.INK_SOFT, false, 700)
		_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(_caption)
		ready.connect(_find_hint.bind(example), CONNECT_ONE_SHOT)
	var ok := CandyButton.new("Close the book", Tones.LEAF, "check", 96)
	ok.pressed.connect(func() -> void: done.emit())
	column.add_child(ok)


func _find_hint(example: BoardState) -> void:
	var found := []
	var service: HintService = App.hints
	var task := WorkerThreadPool.add_task(func() -> void: found.append(service.peek(example)))
	while not WorkerThreadPool.is_task_completed(task):
		await get_tree().process_frame
	WorkerThreadPool.wait_for_task_completion(task)
	if not is_inside_tree():
		return
	var hint: Hint = found[0] if not found.is_empty() else null
	if hint == null:
		_caption.text = ""
		return
	_board.show_hint(hint)
	var pieces := App.piece_set()
	_caption.text = HintCopy.title(hint, example.puzzle.k, pieces.noun, pieces.plural)
