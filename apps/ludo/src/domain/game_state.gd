class_name GameState
extends RefCounted
## The whole match as one value. GameEngine never changes a GameState; it returns
## an updated copy. That keeps the rules easy to test and lets a server replay and
## validate a match later.

var players: Array[Player] = []
var current_index := 0
## The roll waiting to be used, or 0 when the player on turn has not rolled yet.
var last_roll := 0
var consecutive_sixes := 0
var finished := false
## Winning colour, or "" while the game is running.
var winner := ""

## 2 v 2 on a four-seat board: opposite seats are partners. They never capture or
## block each other, a player whose coins are all home moves the partner's coins,
## and the pair wins together.
var teams := false
## Coins a player needs home to win (Quick games use 1 or 2).
var goal := 4
## Kill & Go: a coin may not enter its home column until its player has captured.
var kill_to_enter := false
## Kill & Go: colours that have captured at least once.
var hunters: Array[String] = []
## Points: turns each player gets (0 = not a Points game).
var turn_limit := 0
## Points: turns completed so far (bonus rolls stay inside one turn).
var turns := 0
## Points: each seat's score, by player index.
var scores: Array[int] = []


func copy() -> GameState:
	var s := GameState.new()
	s.players = players.duplicate()
	s.current_index = current_index
	s.last_roll = last_roll
	s.consecutive_sixes = consecutive_sixes
	s.finished = finished
	s.winner = winner
	s.teams = teams
	s.goal = goal
	s.kill_to_enter = kill_to_enter
	s.hunters = hunters.duplicate()
	s.turn_limit = turn_limit
	s.turns = turns
	s.scores = scores.duplicate()
	return s


func player_count() -> int:
	return players.size()


func current_player() -> Player:
	return players[current_index]


func player_of(color: String) -> Player:
	for player in players:
		if player.color == color:
			return player
	return null


func piece_by_id(id: String) -> Piece:
	for player in players:
		for piece in player.pieces:
			if piece.id == id:
				return piece
	return null


func is_team_game() -> bool:
	return teams and players.size() == 4


## Partner of `color` in a team game, or "" when everyone plays alone.
func partner_of(color: String) -> String:
	if not is_team_game():
		return ""
	for i in players.size():
		if players[i].color == color:
			return players[(i + 2) % 4].color
	return ""
