class_name Challenge
extends RefCounted
## "Can you beat my time?": a level and a time as a short code a friend can
## type, e.g. V43-161-K7P2QX (Village level 43 in 2:41, sent by the player
## whose invite code is K7P2QX). Codes come from other people: parse() checks
## every part, and the caller still checks that the level exists.

## Code letter -> pool. The daily's "level" is its day number.
const POOLS := {"V": "village", "O": "observatory", "L": "lantern_garden", "D": "daily"}
const DAILY := "daily"
const MAX_LEVEL := 999_999
const MAX_SECONDS := 359_999

var pool: String
## The 0-based level, or the day number for the daily.
var level: int
var seconds: int
## The sender's invite code, or "".
var inviter := ""


func _init(p_pool: String, p_level: int, p_seconds: int, p_inviter := "") -> void:
	pool = p_pool
	level = p_level
	seconds = clampi(p_seconds, 1, MAX_SECONDS)
	inviter = p_inviter if Invites.is_code(p_inviter) else ""


func is_daily() -> bool:
	return pool == DAILY


## The code to share, or "" for a pool that has no letter.
func code() -> String:
	var letter: Variant = POOLS.find_key(pool)
	if letter == null:
		return ""
	var text := "%s%d-%d" % [letter, level if is_daily() else level + 1, seconds]
	return text + ("-" + inviter if inviter != "" else "")


## The challenge in what a player typed or pasted (a whole message is fine),
## or null when there is none.
static func parse(text: String) -> Challenge:
	var pattern := "(?<![A-Z0-9])([VOLD])(\\d{1,6})-(\\d{1,6})(?:-([2-9A-HJ-NP-Z]{6}))?(?![A-Z0-9])"
	var hit := RegEx.create_from_string(pattern).search(text.left(2000).to_upper())
	if hit == null:
		return null
	var pool_name: String = POOLS[hit.get_string(1)]
	var number := hit.get_string(2).to_int()
	var time := hit.get_string(3).to_int()
	if time < 1 or time > MAX_SECONDS:
		return null
	if pool_name != DAILY:
		number -= 1  # codes count levels from 1
	if number < 0 or number > MAX_LEVEL:
		return null
	return Challenge.new(pool_name, number, time, hit.get_string(4))


## 161 -> "2:41", 3723 -> "1:02:03".
static func time_text(total: int) -> String:
	total = maxi(0, total)
	if total >= 3600:
		return "%d:%02d:%02d" % [total / 3600, total / 60 % 60, total % 60]
	return "%d:%02d" % [total / 60, total % 60]
