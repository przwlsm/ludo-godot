class_name PuzzleSession
extends RefCounted
## One puzzle being played (spec §2): taps and drag-marks, unlimited undo,
## restart, auto-mark, live rule breaks and perfect-solve tracking. Views
## listen to the signals and never change the board themselves.

## The board changed; `cells` are the cells that changed (for animation).
signal changed(state: BoardState, cells: PackedInt32Array)
signal conflicts_changed(cells: PackedInt32Array)
signal solved(perfect: bool)

## Undo keeps this many boards; older ones drop off so memory stays bounded.
const MAX_HISTORY := 400

var puzzle: Puzzle
var state: BoardState
var conflicts := PackedInt32Array()
## True until a hint is used or a rule break is shown.
var perfect := true
var hints_used := 0
var is_solved := false

## Settings, read by tap().
var tap_places := false
var auto_mark := true
var mark_mode := false

var _history: Array[BoardState] = []
## The board the puzzle starts from (empty, or a lesson's given pieces and
## leaves), and cells the player can't change (a lesson's given pieces).
var _start: BoardState
var _locked := {}
## Leaves that auto-mark laid (cell -> true), and the set that goes with each
## board in `_history`. Removing a piece lifts the ones nothing else rules out.
var _auto := {}
var _auto_history: Array[Dictionary] = []
var _stroke_open := false


func _init(p_puzzle: Puzzle, start: BoardState = null, locked := PackedInt32Array()) -> void:
	puzzle = p_puzzle
	state = start if start != null and start.puzzle == puzzle else BoardState.new(puzzle)
	_start = state
	for cell in locked:
		if _valid_cell(cell):
			_locked[cell] = true


## True when auto-mark laid the leaf on `cell` (the board draws those fainter).
func is_auto_mark(cell: int) -> bool:
	return _auto.has(cell)


## True for a tile the player can't change (a given, or a stepping stone).
func is_locked(cell: int) -> bool:
	return _locked.has(cell)


func can_undo() -> bool:
	return not _history.is_empty() and not is_solved


## A tap on a cell: cycles empty -> leaf -> piece (or the chosen tap mode).
func tap(cell: int) -> void:
	if not _playable(cell):
		return
	var current := state.at(cell)
	var next: int
	if mark_mode:
		next = CellState.EMPTY if current == CellState.MARK else CellState.MARK
	elif tap_places:
		next = CellState.EMPTY if current == CellState.PIECE else CellState.PIECE
	else:
		next = CellState.cycled(current)
	_commit({cell: next})


## Drag-marking: begin, paint cells, end. One stroke is one undo step.
## A stroke that starts on a leaf erases leaves; otherwise it lays them.
func begin_stroke() -> void:
	if not is_solved and not _stroke_open:
		_stroke_open = true
		_push_history()


func paint(cell: int, lay_leaf: bool) -> void:
	if not _stroke_open or not _playable(cell):
		return
	var current := state.at(cell)
	if lay_leaf and current == CellState.EMPTY:
		_commit({cell: CellState.MARK}, false)
	elif not lay_leaf and current == CellState.MARK:
		_commit({cell: CellState.EMPTY}, false)


func end_stroke() -> void:
	if _stroke_open:
		_stroke_open = false
		# A stroke that changed nothing leaves no undo step behind.
		if not _history.is_empty() and _history.back().equals(state):
			_history.pop_back()
			_auto_history.pop_back()


func undo() -> void:
	if not can_undo():
		return
	var previous: BoardState = _history.pop_back()
	_auto = _auto_history.pop_back()
	_show(previous)


func restart() -> void:
	if is_solved or state.equals(_start):
		return
	_push_history()
	_auto = {}
	_show(_start)


## Applies a hint: removes wrong cells, places and marks proven ones.
## Any hint ends the chance of a perfect solve.
func apply_hint(hint: Hint) -> void:
	if is_solved or hint == null:
		return
	perfect = false
	var changes := {}
	for cell in hint.remove:
		if _valid_cell(cell):
			changes[cell] = CellState.EMPTY
	for cell in hint.mark:
		if _valid_cell(cell):
			changes[cell] = CellState.MARK
	for cell in hint.place:
		if _valid_cell(cell):
			changes[cell] = CellState.PIECE
	if not changes.is_empty():
		_commit(changes)


## A hint was shown (even without applying it).
func note_hint() -> void:
	hints_used += 1
	perfect = false


func _commit(changes: Dictionary, record := true) -> void:
	if record:
		_push_history()
	var next := state.with_cells(changes)
	var removed := false
	for cell: int in changes:
		_auto.erase(cell)  # the player chose this cell; it is theirs now
		removed = removed or (state.is_piece(cell) and changes[cell] != CellState.PIECE)
	if removed:
		next = _lift_auto_marks(next)
	if auto_mark:
		var marks := {}
		for cell: int in changes:
			if changes[cell] == CellState.PIECE and not state.is_piece(cell):
				for out in Rules.ruled_out_by(next, cell):
					marks[out] = CellState.MARK
					_auto[out] = true
		if not marks.is_empty():
			next = next.with_cells(marks)
	_show(next)


## Clears the auto leaves that no piece left on `next` still rules out, so
## taking a piece away also takes away the leaves it laid.
func _lift_auto_marks(next: BoardState) -> BoardState:
	var lifted := {}
	for cell: int in _auto.keys():
		if next.at(cell) != CellState.MARK:
			_auto.erase(cell)
		elif not Rules.is_ruled_out(next, cell):
			lifted[cell] = CellState.EMPTY
			_auto.erase(cell)
	return next.with_cells(lifted) if not lifted.is_empty() else next


func _show(next: BoardState) -> void:
	var changed_cells := PackedInt32Array()
	for cell in puzzle.cell_count():
		if next.at(cell) != state.at(cell):
			changed_cells.append(cell)
	state = next
	if changed_cells.is_empty():
		return
	changed.emit(state, changed_cells)
	var found := Rules.conflicts(state)
	if found != conflicts:
		conflicts = found
		if not found.is_empty():
			perfect = false
		conflicts_changed.emit(found)
	if Rules.is_solved(state):
		is_solved = true
		solved.emit(perfect)


func _push_history() -> void:
	_history.append(state)
	_auto_history.append(_auto.duplicate())
	if _history.size() > MAX_HISTORY:
		_history.pop_front()
		_auto_history.pop_front()


func _playable(cell: int) -> bool:
	return not is_solved and _valid_cell(cell) and not _locked.has(cell)


func _valid_cell(cell: int) -> bool:
	return cell >= 0 and cell < puzzle.cell_count()
