class_name MatchReward
extends RefCounted
## What a finished match pays one player. `placement` is 1 for a win.

var placement: int
var xp: int
var coins: int
var gems: int


func _init(p_placement: int, p_xp: int, p_coins: int, p_gems: int) -> void:
	placement = p_placement
	xp = p_xp
	coins = p_coins
	gems = p_gems


func won() -> bool:
	return placement == 1
