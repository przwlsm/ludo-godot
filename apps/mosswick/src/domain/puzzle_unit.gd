class_name PuzzleUnit
extends RefCounted
## A row, a column or a region: a group of cells that must hold exactly K pieces.

const ROW := 0
const COLUMN := 1
const REGION := 2

var kind: int
var index: int
var cells: PackedInt32Array

var _members := {}  # cell -> true, for O(1) has()


func _init(p_kind: int, p_index: int, p_cells: PackedInt32Array) -> void:
	kind = p_kind
	index = p_index
	cells = p_cells
	for cell in cells:
		_members[cell] = true


func has(cell: int) -> bool:
	return _members.has(cell)


func is_line() -> bool:
	return kind != REGION
