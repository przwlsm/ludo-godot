class_name AuthGateway
extends RefCounted
## Port: who the player is on the server (spec sections 0 and 1). A guest is an
## anonymous session; a member has an account. Calls may wait on the network,
## so callers `await` them; each returns a ServerReply. This base class is the
## offline version: no server, nobody signed in, every call unavailable.

## The signed-in user changed (signed in, upgraded, signed out).
signal user_changed(user: Dictionary)


## True when a server is configured for this build.
func configured() -> bool:
	return false


## {id, email, guest} for the signed-in user, or {} when nobody is.
func user() -> Dictionary:
	return {}


## Picks up the session saved on the phone, refreshing it if needed.
func restore() -> ServerReply:
	return ServerReply.unavailable("No server is configured.")


## Starts an anonymous guest session.
func sign_in_guest() -> ServerReply:
	return ServerReply.unavailable("No server is configured.")


## Creates an account. A guest session is upgraded in place (same user id, so
## progress carries over); otherwise a new account is registered, which may
## need its email confirmed before it can sign in.
func sign_up(_email: String, _password: String, _username: String) -> ServerReply:
	return ServerReply.unavailable("No server is configured.")


func sign_in(_email: String, _password: String) -> ServerReply:
	return ServerReply.unavailable("No server is configured.")


## Emails a sign-in link to an existing account.
func send_sign_in_link(_email: String) -> ServerReply:
	return ServerReply.unavailable("No server is configured.")


func sign_out() -> ServerReply:
	return ServerReply.unavailable("No server is configured.")


## A valid access token for server calls ("" when signed out or offline).
func access_token() -> String:
	return ""
