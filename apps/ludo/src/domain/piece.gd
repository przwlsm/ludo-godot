class_name Piece
extends RefCounted
## One coin. `progress` is distance travelled, not a board position:
## 0 = in the yard, 1 to 51 = shared track, 52 to 56 = home column, 57 = finished
## (on a four-seat board). LudoBoard turns progress into squares.
## Pieces are never changed after creation; use with_progress() for a moved copy.

const YARD := 0

var id: String
var color: String
var progress: int


func _init(p_id: String, p_color: String, p_progress: int = YARD) -> void:
	id = p_id
	color = p_color
	progress = p_progress


func with_progress(value: int) -> Piece:
	return Piece.new(id, color, value)


func is_in_yard() -> bool:
	return progress == YARD


func has_finished(player_count: int = 4) -> bool:
	return progress == LudoBoard.finish_progress(player_count)
