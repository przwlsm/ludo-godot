class_name WalletGateway
extends RefCounted
## Port: the server-owned wallet (spec section 0). One method per server
## function. Each takes the player's current Profile and replies with the
## Profile updated from what the server returned, so the rest of the app never
## sees server data. Callers `await` them. This base class is the offline
## version: every call is unavailable.


func get_wallet(_profile: Profile) -> ServerReply:
	return _offline()


## Missions, today's spins and ad rewards, and the season pass.
func get_rewards(_profile: Profile) -> ServerReply:
	return _offline()


func claim_daily_gift(_profile: Profile) -> ServerReply:
	return _offline()


func claim_rescue(_profile: Profile) -> ServerReply:
	return _offline()


## On success `data` is {slot, kind, amount, streak_bonus}.
func spin_daily(_profile: Profile) -> ServerReply:
	return _offline()


func claim_mission(_profile: Profile, _mission_id: String) -> ServerReply:
	return _offline()


func buy_season_premium(_profile: Profile) -> ServerReply:
	return _offline()


func claim_season_tier(_profile: Profile, _tier: int, _premium: bool) -> ServerReply:
	return _offline()


func convert_gems(_profile: Profile, _gems: int) -> ServerReply:
	return _offline()


func purchase_item(_profile: Profile, _item_id: String, _expected_price: int) -> ServerReply:
	return _offline()


## Pays a finished offline match once (`match_id` makes retries safe).
func award_match(_profile: Profile, _match_id: String, _won: bool, _eligible: bool, _stats: MatchStats) -> ServerReply:
	return _offline()


## Pays a guest's vault into their new account, once.
func claim_vault(_profile: Profile, _coins: int) -> ServerReply:
	return _offline()


func claim_ad_reward(_profile: Profile, _kind: String) -> ServerReply:
	return _offline()


func _offline() -> ServerReply:
	return ServerReply.unavailable("No server is configured.")
