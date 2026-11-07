class_name AccountRules
## What a new account must look like (spec section 1): a display name of up to
## 20 characters, a username of up to 16 lowercase letters, digits or "_", a
## password of at least 8 characters, and an email address. Each check returns
## "" when fine, or the message to show.

const MAX_DISPLAY_NAME := 20
const MAX_USERNAME := 16
const MIN_PASSWORD := 8


static func display_name_problem(name: String) -> String:
	var trimmed := name.strip_edges()
	if trimmed == "":
		return "Choose a display name."
	if trimmed.length() > MAX_DISPLAY_NAME:
		return "Display names are up to %d characters." % MAX_DISPLAY_NAME
	return ""


static func username_problem(username: String) -> String:
	if username == "":
		return "Choose a username."
	if username.length() > MAX_USERNAME:
		return "Usernames are up to %d characters." % MAX_USERNAME
	if RegEx.create_from_string("^[a-z0-9_]+$").search(username) == null:
		return "Use lowercase letters, numbers and _ only."
	return ""


static func password_problem(password: String) -> String:
	return "" if password.length() >= MIN_PASSWORD else "Passwords need at least %d characters." % MIN_PASSWORD


static func email_problem(email: String) -> String:
	var at := email.strip_edges().find("@")
	return "" if at > 0 and email.strip_edges().find(".", at) > at + 1 else "Enter a valid email address."
