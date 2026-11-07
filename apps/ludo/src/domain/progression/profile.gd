class_name Profile
extends RefCounted
## The player's saved progress as one value: id and name, wallet, XP (level),
## record and win streak, cosmetics, season pass, daily gift, rescue and spin
## streaks, today's counters, daily missions, the Piggy Bank, the Guest Vault
## and the thrones won in cups. The rules never change a Profile; they return an
## updated copy. Numbers follow docs/game-spec.md.

const START_COINS := 1000
const START_GEMS := 20
const DEFAULT_NAME := "Player"
const MAX_NAME := 18

## The player's id (a UUID). Daily missions are picked from it, as on the server.
var uid := ""
var name := DEFAULT_NAME
var coins := START_COINS
var gems := START_GEMS
## All XP ever earned; the level comes from it (Leveling).
var xp := 0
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

## Season pass, for the season numbered `season`.
var season := 0
var pass_xp := 0
var royal := false
var claimed_free: Array[int] = []
var claimed_royal: Array[int] = []

## Daily gift: the last day claimed (-1 = never) and the streak it reached.
var gift_day := -1
var gift_streak := 0
## The last day the comeback rescue was claimed.
var rescue_day := -1
## Lucky spin streak: the last day with a first spin, and the streak it reached.
var spin_day := -1
var spin_streak := 0
## Ludo Club: active through this day number (-1 = never joined).
var club_until := -1
## Coins put by from XP, paid out when bought (see PiggyBank).
var piggy_coins := 0
## A guest's winnings, kept on the phone until they make an account.
var vault_coins := 0
var vault_claimed := false

## Counters that start again each UTC day: "spins", "ad_spins", "paid",
## "ad:<kind>". They belong to day `counts_day`.
var counts_day := -1
var counts := {}

## Daily missions: the day they belong to, progress by mission id, and the ids
## already claimed.
var missions_day := -1
var mission_progress := {}
var missions_claimed: Array[String] = []


func copy() -> Profile:
	var p := Profile.new()
	p.uid = uid
	p.name = name
	p.coins = coins
	p.gems = gems
	p.xp = xp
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
	p.gift_day = gift_day
	p.gift_streak = gift_streak
	p.rescue_day = rescue_day
	p.spin_day = spin_day
	p.spin_streak = spin_streak
	p.club_until = club_until
	p.piggy_coins = piggy_coins
	p.vault_coins = vault_coins
	p.vault_claimed = vault_claimed
	p.counts_day = counts_day
	p.counts = counts.duplicate()
	p.missions_day = missions_day
	p.mission_progress = mission_progress.duplicate()
	p.missions_claimed = missions_claimed.duplicate()
	return p


func owns(id: String) -> bool:
	return owned.has(id)


func is_club(day: int) -> bool:
	return club_until >= day


## A counter for `day` (0 when it was last touched on another day).
func count_on(day: int, key: String) -> int:
	return counts.get(key, 0) if counts_day == day else 0


## Adds to a counter for `day` on this profile, which must be a fresh copy.
func bump(day: int, key: String, amount := 1) -> void:
	if counts_day != day:
		counts_day = day
		counts = {}
	counts[key] = counts.get(key, 0) + amount


func to_dict() -> Dictionary:
	return {
		"uid": uid,
		"name": name,
		"coins": coins,
		"gems": gems,
		"xp": xp,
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
		"gift_day": gift_day,
		"gift_streak": gift_streak,
		"rescue_day": rescue_day,
		"spin_day": spin_day,
		"spin_streak": spin_streak,
		"club_until": club_until,
		"piggy_coins": piggy_coins,
		"vault_coins": vault_coins,
		"vault_claimed": vault_claimed,
		"counts_day": counts_day,
		"counts": counts,
		"missions_day": missions_day,
		"mission_progress": mission_progress,
		"missions_claimed": missions_claimed,
	}


## Rebuilds a Profile from saved data. Anything missing or malformed falls back
## to a new player's value, so a damaged save never crashes the game.
static func from_dict(data: Dictionary) -> Profile:
	var p := Profile.new()
	var saved_uid: Variant = data.get("uid", "")
	if saved_uid is String and saved_uid.length() <= 64:
		p.uid = saved_uid
	var saved_name: Variant = data.get("name", "")
	if saved_name is String:
		p.name = clean_name(saved_name)
	p.coins = maxi(0, _int(data, "coins", p.coins))
	p.gems = maxi(0, _int(data, "gems", p.gems))
	p.xp = maxi(0, _int(data, "xp", 0))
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
	p.gift_day = _int(data, "gift_day", -1)
	p.gift_streak = maxi(0, _int(data, "gift_streak", 0))
	p.rescue_day = _int(data, "rescue_day", -1)
	# Saves before the spec economy kept the spin streak as daily_day/daily_streak.
	p.spin_day = _int(data, "spin_day", _int(data, "daily_day", -1))
	p.spin_streak = maxi(0, _int(data, "spin_streak", _int(data, "daily_streak", 0)))
	p.club_until = _int(data, "club_until", -1)
	p.piggy_coins = clampi(_int(data, "piggy_coins", 0), 0, PiggyBank.CAP)
	p.vault_coins = clampi(_int(data, "vault_coins", 0), 0, GuestVault.CLAIM_CAP)
	p.vault_claimed = data.get("vault_claimed", false) == true
	p.counts_day = _int(data, "counts_day", -1)
	var saved_counts: Variant = data.get("counts", {})
	if saved_counts is Dictionary:
		for key in saved_counts:
			if key is String and (saved_counts[key] is int or saved_counts[key] is float):
				p.counts[key] = maxi(0, int(saved_counts[key]))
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
