class_name AccountGateway
extends RefCounted
## Port: the player's account on a server, and the cloud copy of their save
## and profile. Calls may wait on the network, so callers `await` them; each
## returns a NetReply. This base class is the offline version: no server,
## nobody signed in, every call unavailable.

## The signed-in player changed (signed in, signed out).
signal user_changed(user: Dictionary)


## True when a server is set up for this build.
func configured() -> bool:
	return false


## {id, email} of the signed-in player, or {} when nobody is.
func user() -> Dictionary:
	return {}


## Picks up the session saved on the phone.
func restore() -> NetReply:
	return NetReply.success({})


func sign_up(_email: String, _password: String, _name: String) -> NetReply:
	return _offline()


func sign_in(_email: String, _password: String) -> NetReply:
	return _offline()


## Emails a sign-in code to an existing account.
func send_code(_email: String) -> NetReply:
	return _offline()


func verify_code(_email: String, _code: String) -> NetReply:
	return _offline()


func sign_out() -> NetReply:
	return NetReply.success()


## Deletes the account and its cloud save and profile for good.
func delete_account() -> NetReply:
	return _offline()


## The cloud save: data {"save": Dictionary, "updated_at": String}, or data
## null when the account has none yet.
func load_save() -> NetReply:
	return _offline()


func store_save(_save: Dictionary, _solved: int) -> NetReply:
	return _offline()


## The cloud profile: data {"name": String, "avatar": String}, or null.
func load_profile() -> NetReply:
	return _offline()


func store_profile(_name: String, _avatar: String) -> NetReply:
	return _offline()


func _offline() -> NetReply:
	return NetReply.unavailable("Accounts aren't switched on in this build.")
