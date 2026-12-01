class_name ServerMessage
## Turns a Supabase error reply (Auth or the database API) into words for a
## player. The server's own text never reaches the screen: known error codes
## get a plain sentence, and anything else a calm generic line. The one
## exception is a message the game's own database functions raise on purpose
## (written for players); it passes only if it carries nothing technical.
## In debug builds the raw reply goes to the log, for the developer.

const GENERIC := "Something went wrong on our side. Please try again in a moment."
const SIGN_IN_AGAIN := "Please sign in again."
const TOO_MANY := "Too many tries. Please wait a minute and try again."
const NOT_READY := "This part of the game isn't ready on the server yet. Please try again later."

## Auth (GoTrue) error codes.
const AUTH := {
	"otp_expired": "That code has expired or isn't right. Ask for a new code and try again.",
	"otp_disabled": "Sign-in codes are switched off right now. Please try again later.",
	"over_email_send_rate_limit": "Too many emails were sent. Please wait a minute and try again.",
	"over_sms_send_rate_limit": TOO_MANY,
	"over_request_rate_limit": TOO_MANY,
	"email_address_invalid": "That email address doesn't look right.",
	"email_address_not_authorized": "We can't send email to that address. Please use another one.",
	"validation_failed": "Please check what you typed and try again.",
	"user_already_exists": "This email already has an account. Sign in instead.",
	"email_exists": "This email already has an account. Sign in instead.",
	"invalid_credentials": "That email or password isn't right.",
	"email_not_confirmed": "Please confirm your email first, then sign in.",
	"signup_disabled": "New accounts are closed right now. Please try again later.",
	"email_provider_disabled": "New accounts are closed right now. Please try again later.",
	"user_not_found": "We couldn't find an account with that email.",
	"user_banned": "This account can't sign in.",
	"weak_password": "Please choose a stronger password.",
	"same_password": "Please choose a different password.",
	"session_not_found": SIGN_IN_AGAIN,
	"session_expired": SIGN_IN_AGAIN,
	"refresh_token_not_found": SIGN_IN_AGAIN,
	"refresh_token_already_used": SIGN_IN_AGAIN,
	"bad_jwt": SIGN_IN_AGAIN,
	"no_authorization": SIGN_IN_AGAIN,
}

## Database API (PostgREST / Postgres) error codes.
const DATABASE := {
	"PGRST202": NOT_READY,  # a function is missing
	"PGRST205": NOT_READY,  # a table is missing
	"42883": NOT_READY,
	"42P01": NOT_READY,
	"PGRST301": SIGN_IN_AGAIN,  # the session token was refused
	"PGRST303": SIGN_IN_AGAIN,
	"23505": "That's already taken. Please try another.",
	"23514": "That isn't allowed. Please check what you entered and try again.",
	"23502": "Something is missing. Please check what you entered and try again.",
	"22001": "That's too long. Please make it shorter.",
	"22P02": "Please check what you entered and try again.",
}

## Older Auth replies have no code; their text is matched instead.
const AUTH_TEXT := [
	["token has expired or is invalid", "otp_expired"],
	["rate limit", "over_request_rate_limit"],
	["already registered", "user_already_exists"],
	["already been registered", "user_already_exists"],
	["invalid login credentials", "invalid_credentials"],
	["email not confirmed", "email_not_confirmed"],
	["unable to validate email", "email_address_invalid"],
	["signups not allowed", "signup_disabled"],
	["jwt expired", "session_expired"],
]

## Words that mark a message as technical, never to be shown.
const TECHNICAL := ["function", "relation", "column", "constraint", "schema", "violates", "syntax",
	"null value", "jwt", "pgrst", "permission denied", "uuid", "json", "sql", "postgres", "rpc", "token"]

## Codes the game's own database functions raise with player-ready text.
const OWN_CODES := ["P0001", "42501", "28000"]


## Words for a failed reply: `status` the HTTP status, `body` the decoded body.
static func of(status: int, body: Variant) -> String:
	if OS.is_debug_build():
		print("server refused (%d): %s" % [status, JSON.stringify(body).left(400)])
	var code := code_of(body)
	if AUTH.has(code):
		return AUTH[code]
	if DATABASE.has(code):
		return DATABASE[code]
	var text := _text_of(body)
	var lower := text.to_lower()
	for pair: Array in AUTH_TEXT:
		if lower.contains(pair[0]):
			return AUTH[pair[1]]
	if OWN_CODES.has(code) and _is_plain(text):
		return text
	if status == 401 or status == 403:
		return SIGN_IN_AGAIN
	if status == 429:
		return TOO_MANY
	if status == 404:
		return NOT_READY
	return GENERIC


## The reply's error code ("otp_expired", "23505"...), or "".
static func code_of(body: Variant) -> String:
	if not body is Dictionary:
		return ""
	for key in ["error_code", "code"]:
		var value: Variant = body.get(key)
		if value is String and value != "":
			return value.left(40)
	return ""


static func _text_of(body: Variant) -> String:
	if body is Dictionary:
		for key in ["msg", "error_description", "message", "error"]:
			var text: Variant = body.get(key, "")
			if text is String and text != "":
				return text.left(200)
	return ""


## Short, a sentence, and nothing technical in it.
static func _is_plain(text: String) -> bool:
	if text == "" or text.length() > 120:
		return false
	var lower := text.to_lower()
	for word: String in TECHNICAL:
		if lower.contains(word):
			return false
	return true
