class_name MatchRecorder
extends RefCounted
## Counts what one seat does during a match (sixes, captures, coins home) by
## listening to the session, for missions (OfflineReward clamps them).

var stats := MatchStats.new()
var _color: String


func _init(session: GameSession, color: String) -> void:
	_color = color
	session.rolled.connect(_on_rolled)
	session.moved.connect(_on_moved)


func _on_rolled(color: String, value: int) -> void:
	if color == _color and value == 6:
		stats.sixes += 1


func _on_moved(move: Move, before: GameState, _after: GameState) -> void:
	if before.current_player().color != _color:
		return
	stats.captures += move.captured_ids.size()
	if move.to_progress == LudoBoard.finish_progress(before.player_count()):
		stats.coins_home += 1
