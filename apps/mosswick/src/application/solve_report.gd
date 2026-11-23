class_name SolveReport
extends RefCounted
## What a solve paid, for the result panel.

var acorns: int
var chapter_bonus: int
var first_time: bool
## What the bonus was for, shown on the result panel.
var bonus_name := "Chapter complete"


func _init(p_acorns: int, p_chapter_bonus: int, p_first_time: bool) -> void:
	acorns = p_acorns
	chapter_bonus = p_chapter_bonus
	first_time = p_first_time


func total() -> int:
	return acorns + chapter_bonus
