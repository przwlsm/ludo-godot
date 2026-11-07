class_name MatchReward
extends RefCounted
## What a finished match actually paid one player: the result screen shows
## exactly this, never a number the rules did not pay.

var won: bool
var xp: int
var coins: int
## Coins put in the Guest Vault (guests earn here instead of `coins`).
var vault: int
## True when a win paid no coins because today's paid games were used up.
var capped: bool


func _init(p_won := false, p_xp := 0, p_coins := 0, p_vault := 0, p_capped := false) -> void:
	won = p_won
	xp = p_xp
	coins = p_coins
	vault = p_vault
	capped = p_capped
