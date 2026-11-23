class_name DeductionStep
extends RefCounted
## One proven move: pieces to place and cells to rule out, with the units and
## cells the reasoning is about (a hint highlights them).

var deduction_id: String
var tier: int
var place: PackedInt32Array
var mark: PackedInt32Array
## The rows, columns or regions the reasoning is about.
var focus: Array[PuzzleUnit]
## Cells that cause the move (a piece whose neighbours are ruled out, an assumed cell).
var source: PackedInt32Array


func _init(p_id: String, p_tier: int, p_place: PackedInt32Array, p_mark: PackedInt32Array, p_focus: Array[PuzzleUnit], p_source := PackedInt32Array()) -> void:
	deduction_id = p_id
	tier = p_tier
	place = p_place
	mark = p_mark
	focus = p_focus
	source = p_source


func apply(state: BoardState) -> BoardState:
	var changes := {}
	for cell in mark:
		changes[cell] = CellState.MARK
	for cell in place:
		changes[cell] = CellState.PIECE
	return state.with_cells(changes)


## Every cell this step changes.
func cells() -> PackedInt32Array:
	var all := place.duplicate()
	all.append_array(mark)
	return all
