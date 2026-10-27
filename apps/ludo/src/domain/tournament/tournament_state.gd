class_name TournamentState
extends RefCounted
## The player's weekly tournament and league as one value.

## Week number (weeks since 1970, Monday start, UTC) the points belong to.
var week := 0
var points := 0
var wins := 0
var games := 0
## League division, 1 Bronze to 5 Legend, and the best ever reached.
var division := 1
var best_division := 1
## Last week's settled result, or {} when there is none: week, rank, points,
## coins, gems, from, to, claimed.
var last := {}


func copy() -> TournamentState:
	var s := TournamentState.new()
	s.week = week
	s.points = points
	s.wins = wins
	s.games = games
	s.division = division
	s.best_division = best_division
	s.last = last.duplicate()
	return s


func to_dict() -> Dictionary:
	return {
		"week": week, "points": points, "wins": wins, "games": games,
		"division": division, "best_division": best_division, "last": last,
	}


static func from_dict(data: Dictionary) -> TournamentState:
	var s := TournamentState.new()
	s.week = _int(data.get("week"), 0)
	s.points = maxi(0, _int(data.get("points"), 0))
	s.games = maxi(0, _int(data.get("games"), 0))
	s.wins = clampi(_int(data.get("wins"), 0), 0, s.games)
	s.division = clampi(_int(data.get("division"), 1), 1, WeeklyTournament.DIVISIONS.size())
	s.best_division = clampi(_int(data.get("best_division"), 1), s.division, WeeklyTournament.DIVISIONS.size())
	var saved: Variant = data.get("last", {})
	if saved is Dictionary and saved.has("rank"):
		for key in ["week", "rank", "points", "coins", "gems", "from", "to"]:
			s.last[key] = _int(saved.get(key), 0)
		s.last["claimed"] = saved.get("claimed", false) == true
	return s


static func _int(value: Variant, fallback: int) -> int:
	return int(value) if value is int or value is float else fallback
