extends Control
## Account (optional, guest first): make an account with just a name and an
## email to back the village up, sign in on a new phone with a code sent by
## email, choose which progress to keep when both the phone and the cloud
## have some, and, once signed in, the profile (name, panda avatar, verifying
## the email), backup and sign out. Layout and taps only: App.account does
## the work.

enum Mode { CREATE, SIGN_IN }

var _frame: HubFrame
var _mode := Mode.CREATE
var _code_sent := false
var _verify_sent := false
var _working := false
var _status: Label
var _buttons: Array[CandyButton] = []
var _email: TextField
var _name: TextField
var _code: TextField
var _avatar := ""
var _avatars: Array[AvatarButton] = []
var _back_to := ""
var _confirm_delete := false


func setup(params: Dictionary) -> void:
	var mode: Variant = params.get("mode", "")
	if mode == "sign_in":
		_mode = Mode.SIGN_IN
	var back: Variant = params.get("back", "")
	_back_to = back if back is String and App.SCREENS.has(back) else ""


func _ready() -> void:
	_frame = HubFrame.new("Account", "", true)
	_frame.header.back_pressed.connect(go_back)
	_frame.header.lamps_pressed.connect(func() -> void: App.router.go(App.MARKET))
	add_child(_frame)
	App.account.changed.connect(_rebuild)
	_avatar = App.account.avatar()
	_rebuild()
	_frame.rise_in()


func _exit_tree() -> void:
	if App.account.changed.is_connected(_rebuild):
		App.account.changed.disconnect(_rebuild)


func go_back() -> void:
	if _frame != null and _frame.close_sheet():
		return
	if _mode == Mode.SIGN_IN and _code_sent and not App.account.signed_in():
		_set_mode(Mode.SIGN_IN)  # back to typing the email
		return
	App.router.go(_back_to if _back_to != "" else App.VILLAGE)


# ---------- building ----------

func _rebuild() -> void:
	if _working:
		return  # the reply will rebuild when it lands
	for child in _frame.body.get_children():
		child.queue_free()
	_buttons.clear()
	_avatars.clear()
	var body := _frame.body
	if not App.account.configured():
		body.add_child(_message_card("Accounts are coming soon", "Your village is saved on this phone. Accounts to back it up and play on another phone arrive in a coming update."))
	elif not App.account.pending.is_empty():
		body.add_child(_choice_card())
	elif App.account.signed_in():
		body.add_child(_profile_card())
		body.add_child(_trophies())
		body.add_child(_backup_card())
	else:
		body.add_child(_intro_card())
		body.add_child(_tabs())
		body.add_child(_form())
	_status = UiTheme.label("", Fonts.SMALL, Palette.INK_SOFT, false, 700)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.accessibility_live = AccessibilityServer.LIVE_ASSERTIVE
	body.add_child(_status)


func _intro_card() -> PanelContainer:
	var card := Card.panel(Card.cream(26))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	card.add_child(row)
	var avatar := AvatarButton.new(App.account.avatar(), 120)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(avatar)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 6)
	row.add_child(column)
	column.add_child(_heading("Back up your village"))
	column.add_child(_text("A free account keeps your progress safe and brings it to a new phone. You can keep playing as a guest; nothing leaves this phone until you sign up."))
	return card


func _tabs() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	for entry: Array in [[Mode.CREATE, "New account"], [Mode.SIGN_IN, "Sign in"]]:
		var selected: bool = _mode == entry[0]
		var tab := CandyButton.new(entry[1], Tones.FOREST if selected else Tones.PEACH, "", 80)
		tab.font_size = Fonts.BODY
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.custom_minimum_size.x = 0
		tab.pressed.connect(_set_mode.bind(entry[0]))
		row.add_child(tab)
	return row


func _form() -> PanelContainer:
	var card := Card.panel(Card.cream(28))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	card.add_child(column)
	_email = TextField.new("Email", TextField.Kind.EMAIL, "you@example.com", 254)
	match _mode:
		Mode.CREATE:
			_name = TextField.new("Username", TextField.Kind.TEXT, "letters, numbers or _", Account.MAX_NAME)
			_name.text = App.account.profile_name()
			column.add_child(_name)
			_email.submitted.connect(func(_t: String) -> void: _create())
			column.add_child(_email)
			column.add_child(_text("No password needed. You can verify your email later in your profile."))
			column.add_child(_action("Create account", Tones.LEAF, "check", _create))
		Mode.SIGN_IN:
			column.add_child(_text("We'll email you a 6-digit code. Enter it here to sign in, no password needed."))
			column.add_child(_email)
			if _code_sent:
				_code = TextField.new("Code from the email", TextField.Kind.CODE, "123456", 10)
				_code.submitted.connect(func(_t: String) -> void: _verify())
				column.add_child(_code)
				column.add_child(_action("Sign in", Tones.LEAF, "play", _verify))
				column.add_child(_link("Send a new code", _send_code))
			else:
				_email.submitted.connect(func(_t: String) -> void: _send_code())
				column.add_child(_action("Send code", Tones.LEAF, "arrow", _send_code))
	return card


func _choice_card() -> PanelContainer:
	var pending := App.account.pending
	var card := Card.panel(Card.cream(28))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	card.add_child(column)
	column.add_child(_heading("Which village do you want?"))
	column.add_child(_text("This phone and your account both have progress. Pick one to keep; the other is replaced."))
	column.add_child(_side("This phone", pending.phone, "Keep this phone's", _keep_phone))
	column.add_child(_side("Your account", pending.cloud, "Use my account's", _use_cloud))
	return card


func _side(title: String, summary: Dictionary, label: String, on_press: Callable) -> PanelContainer:
	var card := Card.panel(Card.warm(20))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	card.add_child(column)
	column.add_child(UiTheme.label(title, Fonts.BODY, Palette.INK, true, 700))
	column.add_child(_text("%d levels solved · %d acorns" % [int(summary.get("solved", 0)), int(summary.get("acorns", 0))]))
	column.add_child(_action(label, Tones.FOREST, "check", on_press))
	return card


func _profile_card() -> PanelContainer:
	var card := Card.panel(Card.cream(28))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	card.add_child(column)
	column.add_child(_heading("Your profile"))
	column.add_child(_text("Signed in as %s" % App.account.email()))
	if App.account.email_verified():
		column.add_child(Chip.new("Email verified", "check", Palette.CARD_PEACH, Palette.FOREST, Fonts.SMALL))
	else:
		column.add_child(_verify_box())
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 14)
	row.add_theme_constant_override("v_separation", 14)
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	for avatar_id: String in Account.AVATARS:
		var button := AvatarButton.new(avatar_id, 112, "Avatar: %s" % avatar_id.replace("_", " "))
		button.chosen = avatar_id == _avatar
		button.pressed.connect(_pick_avatar.bind(avatar_id))
		_avatars.append(button)
		row.add_child(button)
	column.add_child(row)
	_name = TextField.new("Username", TextField.Kind.TEXT, "letters, numbers or _", Account.MAX_NAME)
	_name.text = App.account.profile_name()
	_name.submitted.connect(func(_t: String) -> void: _save_profile())
	column.add_child(_name)
	column.add_child(_action("Save profile", Tones.LEAF, "check", _save_profile))
	return card


## Your badge collection, one tap from the profile.
func _trophies() -> TrophyShelf:
	var shelf := TrophyShelf.new()
	shelf.open.connect(func() -> void: App.router.go(App.TROPHIES, {"back": App.ACCOUNT}))
	return shelf


## Not verified yet: send a code to the email, then type it in.
func _verify_box() -> PanelContainer:
	var card := Card.panel(Card.warm(20))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)
	column.add_child(UiTheme.label("Verify your email", Fonts.BODY, Palette.INK, true, 700))
	if not _verify_sent:
		column.add_child(_text("So you can always get back into your village on a new phone. We'll email you a 6-digit code."))
		column.add_child(_action("Verify email", Tones.LEAF, "arrow", _send_verify))
		return card
	column.add_child(_text("Enter the code we sent to %s." % App.account.email()))
	_code = TextField.new("Code from the email", TextField.Kind.CODE, "123456", 10)
	_code.submitted.connect(func(_t: String) -> void: _confirm_verify())
	column.add_child(_code)
	column.add_child(_action("Verify", Tones.LEAF, "check", _confirm_verify))
	column.add_child(_link("Send a new code", _send_verify))
	return card


func _backup_card() -> PanelContainer:
	var card := Card.panel(Card.cream(28))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	card.add_child(column)
	column.add_child(_heading("Backup"))
	var last := App.account.last_backup()
	column.add_child(_text("Your village backs up by itself as you play." + ("" if last == 0 else " Last backup: %s." % _ago(last))))
	column.add_child(_action("Back up now", Tones.SKY, "restart", _back_up))
	column.add_child(_action("Sign out", Tones.PEACH, "back", _sign_out))
	if _confirm_delete:
		column.add_child(_text("Delete your account, its backup and profile for good? This phone keeps its village."))
		column.add_child(_action("Yes, delete my account", Tones.BERRY, "close", _delete))
		column.add_child(_link("Keep my account", func() -> void:
			_confirm_delete = false
			_rebuild()))
	else:
		column.add_child(_link("Delete account", func() -> void:
			_confirm_delete = true
			_rebuild()))
	return card


func _message_card(title: String, text: String) -> PanelContainer:
	var card := Card.panel(Card.cream(28))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	card.add_child(column)
	column.add_child(_heading(title))
	column.add_child(_text(text))
	return card


func _heading(text: String) -> Label:
	var label := UiTheme.label(text, Fonts.HEADING - 2, Palette.INK, true, 700)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _text(text: String) -> Label:
	var label := UiTheme.label(text, Fonts.SMALL + 1, Palette.INK_SOFT, false, 600)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _action(text: String, tone: int, icon: String, on_press: Callable) -> CandyButton:
	var button := CandyButton.new(text, tone, icon, 96)
	button.font_size = Fonts.BODY + 2
	button.pressed.connect(on_press)
	_buttons.append(button)
	return button


func _link(text: String, on_press: Callable) -> Button:
	return TextLink.new(text, on_press)


# ---------- actions ----------

func _set_mode(mode: Mode) -> void:
	var email := _email.text if _email != null and is_instance_valid(_email) else ""
	_mode = mode
	_code_sent = false
	_rebuild()
	if email != "" and _email != null:
		_email.text = email


func _create() -> void:
	var reply: NetReply = await _run(App.account.create_account.bind(_email.text, _name.text, _avatar), "Account made and your village is backed up. Verify your email in your profile any time.")
	if reply != null and reply.message == Account.EMAIL_TAKEN and is_inside_tree():
		_set_mode(Mode.SIGN_IN)  # keeps the email typed
		_say(Account.EMAIL_TAKEN)


func _send_code() -> void:
	var reply: NetReply = await _run(App.account.send_code.bind(_email.text), "")
	if reply != null and reply.ok():
		var email := _email.text
		_code_sent = true
		_rebuild()
		_email.text = email
		_say("Code sent to %s. It can take a minute to arrive." % email)


func _verify() -> void:
	await _run(App.account.verify_code.bind(_email.text, _code.text), "Welcome back!")


func _send_verify() -> void:
	var reply: NetReply = await _run(App.account.send_code.bind(App.account.email()), "")
	if reply != null and reply.ok() and is_inside_tree():
		_verify_sent = true
		_rebuild()
		_say("Code sent to %s. It can take a minute to arrive." % App.account.email())


func _confirm_verify() -> void:
	var reply: NetReply = await _run(App.account.verify_email.bind(_code.text), "")
	if reply != null and reply.ok() and is_inside_tree():
		_verify_sent = false
		_rebuild()
		_say("Email verified. Your account is safe.")
		UiFeedback.reward()


func _keep_phone() -> void:
	await _run(App.account.keep_phone, "Kept this phone's village and backed it up.")


func _use_cloud() -> void:
	await _run(App.account.use_cloud, "")


func _back_up() -> void:
	await _run(App.account.back_up.bind(true), "Backed up.")


func _sign_out() -> void:
	_working = true
	_set_busy(true)
	await App.account.sign_out()
	_working = false
	_rebuild()
	_say("Signed out. This phone keeps its village; you're playing as a guest.")


func _delete() -> void:
	_confirm_delete = false
	await _run(App.account.delete_account, "Account deleted. You're playing as a guest; this phone keeps its village.")


func _pick_avatar(avatar_id: String) -> void:
	_avatar = avatar_id
	for button in _avatars:
		button.chosen = button.avatar_id == avatar_id


func _save_profile() -> void:
	await _run(App.account.set_profile.bind(_name.text, _avatar), "Profile saved.")


## Waits for an account call with the buttons off, then shows how it went.
## A cloud save that came down reloads the game (App routes to the Village).
func _run(action: Callable, done_text: String) -> NetReply:
	_working = true
	_set_busy(true)
	_say("One moment...")
	var reply: NetReply = await action.call()
	_working = false
	if not is_inside_tree():
		return reply
	if reply.ok() and reply.data is Dictionary and reply.data.get("restored", false):
		return reply  # the game is reloading
	if reply.ok():
		_rebuild()
		if done_text != "":
			_say(done_text)
			UiFeedback.reward()
	else:
		_set_busy(false)
		_say("")
		App.report(reply)
	return reply


func _set_busy(on: bool) -> void:
	for button in _buttons:
		if is_instance_valid(button):
			button.disabled = on


func _say(text: String) -> void:
	if _status != null and is_instance_valid(_status):
		_status.text = text


func _ago(unix: int) -> String:
	var seconds := maxi(0, int(Time.get_unix_time_from_system()) - unix)
	if seconds < 90:
		return "just now"
	if seconds < 5400:
		return "%d minutes ago" % (seconds / 60)
	if seconds < 129600:
		return "%d hours ago" % (seconds / 3600)
	return "%d days ago" % (seconds / 86400)
