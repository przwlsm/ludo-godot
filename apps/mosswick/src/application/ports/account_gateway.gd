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


## Makes an account from an email alone and signs it in at once; the email
## is verified later. Refused with Account.EMAIL_TAKEN when the email
## already has an account.
func sign_up(_email: String, _name: String) -> NetReply:
	return _offline()


## Emails a 6-digit code to an existing account (to sign in, or to verify).
func send_code(_email: String) -> NetReply:
	return _offline()


## Signs in with the code from send_code.
func verify_code(_email: String, _code: String) -> NetReply:
	return _offline()


## Records that the player proved they own the email, which only a login
## made with an emailed code can do: data {"verified": bool, "newly": bool}.
## The first time, the server also locks the account to this owner (other
## logins end, no password works), in case someone else made it with their
## address.
func confirm_email() -> NetReply:
	return _offline()


## data {"verified": bool}: whether the signed-in player's email is verified.
func email_verified() -> NetReply:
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


## Whether a username is free: data {"available": bool}. Works before
## signing in (the sign-up form asks).
func username_available(_name: String) -> NetReply:
	return _offline()


## `title`: a title id the player has earned (Account.TITLES), or "".
func store_profile(_name: String, _avatar: String, _title := "") -> NetReply:
	return _offline()


## The player's invite code and how their invites stand, with the rules the
## server pays by (untrusted shape: Invites checks it).
func my_invite() -> NetReply:
	return _offline()


## Enters a friend's invite code: data {"result": "joined" | "unknown" |
## "own" | "already" | "too_late" | "full" | "slow", "paid": bool}. "slow":
## too many wrong codes today.
func redeem_invite(_code: String) -> NetReply:
	return _offline()


## Takes the lamps the server holds for the player, once: data {"lamps": int,
## "gifts": [{"amount", "reason", "friend"}]}.
func collect_gifts() -> NetReply:
	return _offline()


## Adds the owner of an invite code as a friend: data {"result": "added" |
## "unknown" | "own" | "already" | "full" | "slow", "name": String}.
func add_friend(_code: String) -> NetReply:
	return _offline()


## Records the player's time on a daily puzzle (the first one counts).
func post_daily_time(_day: int, _seconds: int) -> NetReply:
	return _offline()


## The player's and friends' times on a day: data {"friends": int, "times":
## [{"name", "avatar", "seconds", "me"}]} (untrusted shape).
func friends_daily(_day: int) -> NetReply:
	return _offline()


## This week's league among the player and friends (the week holding `day`,
## Monday to Sunday): data {"friends": int, "week_start": int, "rows":
## [{"name", "avatar", "days", "seconds", "me"}]} (untrusted shape).
func friends_week(_day: int) -> NetReply:
	return _offline()


func _offline() -> NetReply:
	return NetReply.unavailable("Accounts aren't switched on in this build.")
