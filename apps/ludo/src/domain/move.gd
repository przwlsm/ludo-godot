class_name Move
extends RefCounted
## One legal move: which coin, from where to where, and whose coins it sends home.

var piece_id: String
var from_progress: int
var to_progress: int
var captured_ids: Array[String]


func _init(p_piece_id: String, p_from: int, p_to: int, p_captured: Array[String] = []) -> void:
	piece_id = p_piece_id
	from_progress = p_from
	to_progress = p_to
	captured_ids = p_captured
