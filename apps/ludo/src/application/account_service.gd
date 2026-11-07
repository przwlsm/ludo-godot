class_name AccountService
extends RefCounted
## Who the player is, and keeping the phone's wallet in step with the server
## (spec sections 0 and 1). A guest is an anonymous session with no wallet: its
## winnings go to the Guest Vault. A member's wallet lives on the server, and
## sync() copies it onto the phone. With no server configured the game plays
## offline with the phone's own wallet, as before accounts existed.

signal changed

var _auth: AuthGateway
var _wallet: WalletGateway
var _profiles: ProfileService


func _init(auth: AuthGateway, wallet: WalletGateway, profiles: ProfileService) -> void:
	_auth = auth
	_wallet = wallet
	_profiles = profiles
	_auth.user_changed.connect(func(_user: Dictionary) -> void: _follow())
	_follow()


func configured() -> bool:
	return _auth.configured()


## {id, email, guest}, or {} when nobody is signed in.
func user() -> Dictionary:
	return _auth.user()


func signed_in() -> bool:
	return not user().is_empty()


func is_guest() -> bool:
	return user().get("guest", false)


func is_member() -> bool:
	return signed_in() and not is_guest()


## Picks up the saved session at start-up.
func start() -> ServerReply:
	var reply: ServerReply = await _auth.restore()
	_follow()
	return reply


func continue_as_guest() -> ServerReply:
	return await _auth.sign_in_guest()


## Makes an account (a guest is upgraded in place, keeping their progress).
## Checks the spec's rules before asking the server.
func sign_up(email: String, password: String, username: String) -> ServerReply:
	for problem in [AccountRules.email_problem(email), AccountRules.username_problem(username), AccountRules.password_problem(password)]:
		if problem != "":
			return ServerReply.refused(problem)
	var reply: ServerReply = await _auth.sign_up(email, password, username)
	if reply.ok() and is_guest():
		# With email confirmation on, the guest stays a guest until the link
		# in the email is opened.
		return ServerReply.refused("Check your email and open the link to finish your account.")
	return reply


func sign_in(email: String, password: String) -> ServerReply:
	if AccountRules.email_problem(email) != "":
		return ServerReply.refused(AccountRules.email_problem(email))
	return await _auth.sign_in(email, password)


func send_sign_in_link(email: String) -> ServerReply:
	if AccountRules.email_problem(email) != "":
		return ServerReply.refused(AccountRules.email_problem(email))
	return await _auth.send_sign_in_link(email)


func sign_out() -> ServerReply:
	return await _auth.sign_out()


## Copies the member's server wallet, missions and season pass onto the phone.
func sync() -> ServerReply:
	if not is_member():
		return ServerReply.refused("Only members have a server wallet.")
	var wallet: ServerReply = await _wallet.get_wallet(_profiles.profile)
	if not wallet.ok():
		return wallet
	var rewards: ServerReply = await _wallet.get_rewards(wallet.profile)
	var latest := rewards.profile if rewards.ok() else wallet.profile
	_profiles.adopt(latest)
	return rewards if not rewards.ok() else ServerReply.success(latest)


func _follow() -> void:
	_profiles.set_guest(is_guest())
	changed.emit()
