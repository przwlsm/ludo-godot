class_name Lesson
extends RefCounted
## One tutorial lesson (spec §5.1): a tiny puzzle, the pieces and leaves it
## starts with, and what Barnaby says before and after. Read from
## data/tutorial.json, which is treated as untrusted: a lesson whose puzzle
## doesn't decode, or whose givens contradict its solution, is dropped.

const MAX_TEXT := 300

var title: String
var intro: String
var done: String
## What Barnaby says when the player has been quiet a while ({piece} words).
var hint: String
var puzzle: Puzzle
var pieces: PackedInt32Array
var marks: PackedInt32Array


static func list_from(data: Dictionary) -> Array[Lesson]:
	var out: Array[Lesson] = []
	var raw: Variant = data.get("lessons")
	if not raw is Array:
		return out
	for entry: Variant in raw:
		if entry is Dictionary:
			var lesson := from_dict(entry)
			if lesson != null:
				out.append(lesson)
	return out


static func from_dict(data: Dictionary) -> Lesson:
	var puzzle := PuzzleCodec.decode(SafeRead.text(data, "puzzle", "", 512))
	if puzzle == null:
		return null
	var lesson := Lesson.new()
	lesson.puzzle = puzzle
	lesson.title = SafeRead.text(data, "title", "", MAX_TEXT)
	lesson.intro = SafeRead.text(data, "intro", "", MAX_TEXT)
	lesson.done = SafeRead.text(data, "done", "", MAX_TEXT)
	lesson.hint = SafeRead.text(data, "hint", "Try the glowing tile: tap it twice for a {piece}.", MAX_TEXT)
	var last := puzzle.cell_count() - 1
	lesson.pieces = SafeRead.int_list(data, "pieces", 0, last, puzzle.cell_count())
	lesson.marks = SafeRead.int_list(data, "marks", 0, last, puzzle.cell_count())
	for cell in lesson.pieces:
		if not puzzle.is_solution_cell(cell):
			return null
	for cell in lesson.marks:
		if puzzle.is_solution_cell(cell):
			return null
	return lesson


## The board the lesson starts from.
## A nudge after a quiet moment: {"remove": cell} for a piece that isn't
## part of the answer, else {"place": cell} for the next piece still missing,
## or {} when the board is solved.
func nudge(state: BoardState) -> Dictionary:
	for cell in state.pieces():
		if not puzzle.is_solution_cell(cell):
			return {"remove": cell}
	for cell in puzzle.solution:
		if not state.is_piece(cell):
			return {"place": cell}
	return {}


func start_state() -> BoardState:
	var changes := {}
	for cell in marks:
		changes[cell] = CellState.MARK
	for cell in pieces:
		changes[cell] = CellState.PIECE
	return BoardState.new(puzzle).with_cells(changes)


## A lesson text with the piece names filled in ({piece}, {pieces}, {Pieces}).
static func words(text: String, noun: String, plural: String) -> String:
	return text.replace("{piece}", noun).replace("{pieces}", plural).replace("{Pieces}", plural.capitalize())
