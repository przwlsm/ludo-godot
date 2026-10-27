class_name FriendDirectory
extends RefCounted
## Port: the player's friends, friend requests and challenges. Today a local
## adapter keeps them on the phone; an online service can replace it in App
## without touching the screens. A friend is a Dictionary:
##   {"id": String, "name": String, "status": "online" | "in_game" | "away" | "offline"}
## A challenge is {"from": friend, "mode": String, "players": int}.

signal changed

const ONLINE := "online"
const IN_GAME := "in_game"
const AWAY := "away"
const OFFLINE := "offline"


func friends() -> Array:
	return []


func requests() -> Array:
	return []


func sent() -> Array:
	return []


## Sends a friend request by username or id; false if it cannot be sent.
func send_request(_name_or_id: String) -> bool:
	return false


func accept(_id: String) -> void:
	pass


func decline(_id: String) -> void:
	pass


## The challenge waiting for the player, or an empty Dictionary.
func live_challenge() -> Dictionary:
	return {}


## What a status reads as under a name.
static func status_text(status: String) -> String:
	match status:
		ONLINE:
			return "Online"
		IN_GAME:
			return "In a game"
		AWAY:
			return "Away"
	return "Offline"
