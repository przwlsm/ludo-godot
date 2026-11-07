class_name MatchStats
extends RefCounted
## What one seat did during a match: it fills missions and achievements.

var sixes := 0
var captures := 0
var coins_home := 0


func _init(p_sixes := 0, p_captures := 0, p_coins_home := 0) -> void:
	sixes = p_sixes
	captures = p_captures
	coins_home = p_coins_home
