class_name SolveReport
extends RefCounted
## What a solve paid, for the result panel.

var acorns: int
var chapter_bonus: int
var first_time: bool
## 1..3 stars for this solve (0 when the puzzle has none, like the daily).
var stars := 0
## The best this level had before, and acorns for stars earned on a replay.
var stars_before := 0
var star_bonus := 0
## Seconds taken and the target time (0 when not kept).
var seconds := 0
var par := 0
## What the bonus was for, shown on the result panel.
var bonus_name := "Chapter complete"
## The best time this level had before this solve (0 when none), and whether
## this solve beat it.
var best_before := 0
var new_best := false
## The mystery gift: what opened on this solve ({} when none), and how many
## new solves count towards the next one, out of `gift_every` (0: no box).
var gift := {}
var gift_count := 0
var gift_every := 0
## True once an ad has doubled this solve's acorns.
var doubled := false
## Extra acorns from the village's perks, and which perks paid them.
var perk_bonus := 0
var perk_name := ""
## True when the puzzle was solved without a mistake or hint.
var perfect := false
## The area this solve finished (its last unsolved level), or "", and the
## lamps that paid.
var area_done := ""
var area_lamps := 0
## Lamps for a daily streak milestone (15, 30... days), and the streak.
var streak_lamps := 0
var streak_days := 0


func _init(p_acorns: int, p_chapter_bonus: int, p_first_time: bool) -> void:
	acorns = p_acorns
	chapter_bonus = p_chapter_bonus
	first_time = p_first_time


func total() -> int:
	return acorns + chapter_bonus + star_bonus + perk_bonus
