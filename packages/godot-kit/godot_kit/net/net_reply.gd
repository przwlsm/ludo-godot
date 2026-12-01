class_name NetReply
extends RefCounted
## What a server call came back with: it worked (with any data), the server
## refused it (wrong password, bad code: `message` says why), or the server
## could not be reached.

const OK := "ok"
const REFUSED := "refused"
const UNAVAILABLE := "unavailable"

var status := OK
## A message for the player when the call did not work (always plain words:
## see ServerMessage).
var message := ""
## The server's error code when it refused ("23505", "otp_expired"), for
## code that needs to tell refusals apart; never shown.
var code := ""
var data: Variant


func ok() -> bool:
	return status == OK


static func success(p_data: Variant = null) -> NetReply:
	var reply := NetReply.new()
	reply.data = p_data
	return reply


static func refused(p_message: String) -> NetReply:
	var reply := NetReply.new()
	reply.status = REFUSED
	reply.message = p_message
	return reply


static func unavailable(p_message := "Could not reach the server. Check your connection and try again.") -> NetReply:
	var reply := NetReply.new()
	reply.status = UNAVAILABLE
	reply.message = p_message
	return reply
