class_name ServerReply
extends RefCounted
## What a server call came back with. Either it worked (with the updated
## Profile and any extra data), or the server refused it under a game rule
## ("Today's gift is claimed"), or the server could not be reached. A refusal
## is shown as is; "unavailable" marks the wallet stale until the next good
## answer (spec section 1).

const OK := "ok"
const REFUSED := "refused"
const UNAVAILABLE := "unavailable"

var status := OK
## A message for the player when the call did not work.
var message := ""
## The Profile after the call, when the call returns a wallet.
var profile: Profile
## Anything else the call returned (a spin's slot, a user record, ...).
var data: Variant


func ok() -> bool:
	return status == OK


static func success(p_profile: Profile = null, p_data: Variant = null) -> ServerReply:
	var reply := ServerReply.new()
	reply.profile = p_profile
	reply.data = p_data
	return reply


static func refused(p_message: String) -> ServerReply:
	var reply := ServerReply.new()
	reply.status = REFUSED
	reply.message = p_message
	return reply


static func unavailable(p_message := "Could not reach the server. Check your connection and try again.") -> ServerReply:
	var reply := ServerReply.new()
	reply.status = UNAVAILABLE
	reply.message = p_message
	return reply
