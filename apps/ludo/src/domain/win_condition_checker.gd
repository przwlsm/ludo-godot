class_name WinConditionChecker
## Who has won, if anyone. In a team game a pair wins once both partners reach the
## goal; the winner named is `mover` when they belong to that pair.


static func find_winner(players: Array[Player], teams := false, mover := "", goal := 4) -> String:
	var count := players.size()
	if teams and count == 4:
		for i in 2:
			var a := players[i]
			var b := players[i + 2]
			if a.coins_home(count) >= goal and b.coins_home(count) >= goal:
				return mover if (a.color == mover or b.color == mover) else a.color
		return ""
	for player in players:
		if player.coins_home(count) >= goal:
			return player.color
	return ""
