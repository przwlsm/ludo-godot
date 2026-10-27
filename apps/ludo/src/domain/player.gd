class_name Player
extends RefCounted
## One seat and its coins. Never changed after creation.

var color: String
var pieces: Array[Piece]


func _init(p_color: String, p_pieces: Array[Piece]) -> void:
	color = p_color
	pieces = p_pieces


func coins_home(player_count: int = 4) -> int:
	var home := 0
	for piece in pieces:
		if piece.has_finished(player_count):
			home += 1
	return home


func has_won(player_count: int = 4) -> bool:
	return coins_home(player_count) == pieces.size()


func total_progress() -> int:
	var total := 0
	for piece in pieces:
		total += piece.progress
	return total
