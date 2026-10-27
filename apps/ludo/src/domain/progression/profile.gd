class_name Profile
extends RefCounted
## The player's saved progress as one value: their name, wallet, record and
## win streak, cosmetics, Royal Pass,
## lucky-spin streak, daily missions and the thrones won in cups. Progression never changes a Profile; it returns an updated copy.

const START_COINS := 1000
const START_GEMS := 120
const DEFAULT_NAME := "Player"
const MAX_NAME := 18

var name := DEFAULT_NAME
var coins := START_COINS
var gems := START_GEMS
var games := 0
var wins := 0
## Wins in a row now, and the most ever.
var win_streak := 0
var best_streak := 0
var owned: Array[String] = Cosmetics.defaults()
var board := Cosmetics.DEFAULT_BOARD
var dice := Cosmetics.DEFAULT_DICE
var table := Cosmetics.DEFAULT_TABLE
var pawn := Cosmetics.DEFAULT_PAWN
## Cups won: hall id -> times won. A hall won at least once has its throne.
var thrones := {}

## Royal Pass, for the season numbered `season`.
var season := 0
var pass_xp := 0
var royal := false
var claimed_free: Array[int] = []
var claimed_royal: Array[int] = []

## Lucky spin: the last day number spun (-1 = never) and the current streak.
var daily_day := -1
var daily_streak := 0

## Daily missions: the day they belong to, progress by mission id, and the ids
## already claimed.
var missions_day := -1
var mission_progress := {}
var missions_claimed: Array[String] = []


func copy() -> Profile:
	var p := Profile.new()
	p.name = name
	p.coins = coins
	p.gems = gems
	p.games = games
	p.wins = wins
	p.win_streak = win_streak
	p.best_streak = best_streak
	p.owned = owned.duplicate()
	p.board = board
	p.dice = dice
	p.table = table
	p.pawn = pawn
	p.thrones = thrones.duplicate()
	p.season = season
	p.pass_xp = pass_xp
	p.royal = royal
	p.claimed_free = claimed_free.duplicate()
	p.claimed_royal = claimed_royal.duplicate()
	p.daily_day = daily_day
	p.daily_streak = daily_streak
	p.missions_day = missions_day
	p.mission_progress = mission_progress.duplicate()
	p.missions_claimed = missions_claimed.duplicate()
	return p


func owns(id: String) -> bool:
	return owned.has(id)


func to_dict() -> Dictionary:
	return {
		"name": name,
		"coins": coins,
		"gems": gems,
		"games": games,
		"wins": wins,
		"win_streak": win_streak,
		"best_streak": best_streak,
		"owned": owned,
		"board": board,
		"dice": dice,
		"table": table,
		"pawn": pawn,
		"thrones": thrones,
		"season": season,
		"pass_xp": pass_xp,
		"royal": royal,
		"claimed_free": claimed_free,
		"claimed_royal": claimed_royal,
		"daily_day": daily_day,
		"daily_streak": daily_streak,
		"missions_day": missions_day,
		"mission_progress": mission_progress,
		"missions_claimed": missions_claimed,
	}


## Rebuilds a Profile from saved data. Anything missing or malformed falls back
## to a new player's value, so a damaged save never crashes the game.
static func from_dict(data: Dictionary) -> Profile:
	var p := Profile.new()
	var saved_name: Variant = data.get("name", "")
	if saved_name is String:
		p.name = clean_name(saved_name)
	p.coins = maxi(0, _int(data, "coins", p.coins))
	p.gems = maxi(0, _int(data, "gems", p.gems))
	p.games = maxi(0, _int(data, "games", 0))
	p.wins = clampi(_int(data, "wins", 0), 0, p.games)
	p.best_streak = clampi(_int(data, "best_streak", 0), 0, p.wins)
	p.win_streak = clampi(_int(data, "win_streak", 0), 0, p.best_streak)
	for id in data.get("owned", []):
		if id is String and Cosmetics.is_known(id) and not p.owned.has(id):
			p.owned.append(id)
	var board_id: Variant = data.get("board", "")
	if board_id is String and p.owned.has(board_id) and Cosmetics.kind_of(board_id) == Cosmetics.BOARD:
		p.board = board_id
	var dice_id: Variant = data.get("dice", "")
	if dice_id is String and p.owned.has(dice_id) and Cosmetics.kind_of(dice_id) == Cosmetics.DICE:
		p.dice = dice_id
	var table_id: Variant = data.get("table", "")
	if table_id is String and p.owned.has(table_id) and Cosmetics.kind_of(table_id) == Cosmetics.TABLE:
		p.table = table_id
	var pawn_id: Variant = data.get("pawn", "")
	if pawn_id is String and p.owned.has(pawn_id) and Cosmetics.kind_of(pawn_id) == Cosmetics.PAWN:
		p.pawn = pawn_id
	var won: Variant = data.get("thrones", {})
	if won is Dictionary:
		for hall in won:
			if hall is String and Cups.hall(hall) != null and (won[hall] is int or won[hall] is float) and won[hall] > 0:
				p.thrones[hall] = int(won[hall])
	p.season = _int(data, "season", 0)
	p.pass_xp = clampi(_int(data, "pass_xp", 0), 0, RoyalPass.MAX_XP)
	p.royal = data.get("royal", false) == true
	p.claimed_free = _tiers(data.get("claimed_free", []))
	p.claimed_royal = _tiers(data.get("claimed_royal", []))
	p.daily_day = _int(data, "daily_day", -1)
	p.daily_streak = maxi(0, _int(data, "daily_streak", 0))
	p.missions_day = _int(data, "missions_day", -1)
	var saved_progress: Variant = data.get("mission_progress", {})
	if saved_progress is Dictionary:
		for id in saved_progress:
			if id is String and (saved_progress[id] is int or saved_progress[id] is float):
				p.mission_progress[id] = maxi(0, int(saved_progress[id]))
	for id in data.get("missions_claimed", []):
		if id is String and not p.missions_claimed.has(id):
			p.missions_claimed.append(id)
	return p


## A name as the player typed it, tidied: trimmed, spaces squeezed, cut to
## MAX_NAME; empty becomes the default.
static func clean_name(text: String) -> String:
	var words := text.strip_edges().split(" ", false)
	var joined := " ".join(words).left(MAX_NAME).strip_edges()
	return joined if joined != "" else DEFAULT_NAME


static func _int(data: Dictionary, key: String, fallback: int) -> int:
	var value: Variant = data.get(key)
	if value is int or value is float:
		return int(value)
	return fallback


static func _tiers(values: Variant) -> Array[int]:
	var out: Array[int] = []
	if values is Array:
		for value in values:
			if (value is int or value is float) and int(value) >= 1 and int(value) <= RoyalPass.TIERS:
				if not out.has(int(value)):
					out.append(int(value))
	return out
