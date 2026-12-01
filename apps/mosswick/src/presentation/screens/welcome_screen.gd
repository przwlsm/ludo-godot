extends Control
## Welcome (first launch): the new player picks a panda avatar, a unique
## username (checked as they type) and their email, and is in at once; the
## email is verified later from the profile. Returning players sign in
## instead. With no connection the player can start offline: the avatar and
## name stay on the phone and the welcome comes back next launch. Layout and
## taps only: App.account does the work.

## Seconds of quiet typing before the username is checked.
const CHECK_AFTER := 0.6

var _then := App.STORY
var _avatar := Account.AVATARS[0]
var _avatars: Array[AvatarButton] = []
var _name: TextField
var _name_note: Label
var _email: TextField
var _start: CandyButton
var _status: Label
var _offline: Button
var _timer: Timer
var _checked := ""  # the last name the server called free
var _working := false


## `then`: the screen to open afterwards (the story, or the Village).
func setup(params: Dictionary) -> void:
	var then: Variant = params.get("then", "")
	if then is String and App.SCREENS.has(then):
		_then = then


func _ready() -> void:
	_avatar = App.account.avatar()
	_timer = Timer.new()
	_timer.one_shot = true
	_timer.wait_time = CHECK_AFTER
	_timer.timeout.connect(_check_name)
	add_child(_timer)
	var page := MarginContainer.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		page.add_theme_constant_override("margin_" + side, int(Palette.GUTTER))
	page.add_theme_constant_override("margin_top", 40)
	page.add_theme_constant_override("margin_bottom", 24)
	add_child(page)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(scroll)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 22)
	scroll.add_child(column)
	column.add_child(Ribbon.new("Welcome, keeper!", Tones.FOREST, 96, Fonts.TITLE - 6))
	var hello := UiTheme.label("Make your keeper: pick a look and a name. Your progress is saved to it, on any phone.", Fonts.BODY - 2, Palette.INK, false, 600)
	hello.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hello.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hello)
	column.add_child(_form())
	_status = UiTheme.label("", Fonts.SMALL, Palette.INK_SOFT, false, 700)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.accessibility_live = AccessibilityServer.LIVE_ASSERTIVE
	column.add_child(_status)
	column.add_child(_link("Already have an account? Sign in", _sign_in))
	_offline = _link("No connection? Start offline for now", _start_offline)
	_offline.visible = false
	column.add_child(_offline)
	Motion.rise_in([column])
	_refresh_start()


## Android back: back to the title.
func go_back() -> void:
	App.router.go(App.TITLE)


func _form() -> PanelContainer:
	var card := Card.panel(Card.cream(28))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	card.add_child(column)
	column.add_child(_heading("Choose your look"))
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 12)
	for avatar_id: String in Account.AVATARS:
		var button := AvatarButton.new(avatar_id, 104, "Avatar: %s" % avatar_id.replace("_", " "))
		button.chosen = avatar_id == _avatar
		button.pressed.connect(_pick_avatar.bind(avatar_id))
		_avatars.append(button)
		row.add_child(button)
	column.add_child(row)
	_name = TextField.new("Username", TextField.Kind.TEXT, "letters, numbers or _", Account.MAX_NAME)
	_name.text = App.account.profile_name() if Account.username_problem(App.account.profile_name()) == "" else ""
	_name.input.text_changed.connect(_on_name_typed)
	column.add_child(_name)
	_name_note = UiTheme.label("Unique to you. Friends see it on the boards.", Fonts.TINY, Palette.INK_SOFT, false, 700)
	_name_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_note.accessibility_live = AccessibilityServer.LIVE_POLITE
	column.add_child(_name_note)
	_email = TextField.new("Email", TextField.Kind.EMAIL, "you@example.com", 254)
	_email.input.text_changed.connect(func(_t: String) -> void: _refresh_start())
	_email.submitted.connect(func(_t: String) -> void: _create())
	column.add_child(_email)
	var note := UiTheme.label("No password needed. Verify your email later from your profile. Other players never see it.", Fonts.TINY, Palette.INK_SOFT, false, 700)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	_start = CandyButton.new("Start playing", Tones.LEAF, "play", 100)
	_start.pressed.connect(_create)
	column.add_child(_start)
	if _name.text != "":
		_on_name_typed(_name.text)
	return card


func _pick_avatar(avatar_id: String) -> void:
	_avatar = avatar_id
	for button in _avatars:
		button.chosen = button.avatar_id == avatar_id


# ---------- the username, checked as it is typed ----------

func _on_name_typed(text: String) -> void:
	_checked = ""
	var problem := Account.username_problem(Account.clean_name(text))
	if text.strip_edges() == "":
		_note("Unique to you. Friends see it on the boards.", Palette.INK_SOFT)
	elif problem != "":
		_note(problem, Palette.BAD)
	else:
		_note("Checking...", Palette.INK_SOFT)
		_timer.start()
	_refresh_start()


func _check_name() -> void:
	var asked := Account.clean_name(_name.text)
	var reply: NetReply = await App.account.check_username(asked)
	if not is_inside_tree() or Account.clean_name(_name.text) != asked:
		return  # typed on since: a newer check is coming
	if reply.ok() and reply.data.available:
		_checked = asked
		_note("✓ %s is free" % asked, Palette.GOOD)
	elif reply.ok():
		_note("✗ " + Account.NAME_TAKEN, Palette.BAD)
	elif reply.status == NetReply.UNAVAILABLE:
		_note("No connection. We'll check when you start.", Palette.INK_SOFT)
	elif reply.message == Account.SERVER_NOT_READY:
		_note("Can't check names yet: the server needs an update.", Palette.INK_SOFT)
	else:
		_note(reply.message, Palette.BAD)
	_refresh_start()


func _note(text: String, colour: Color) -> void:
	_name_note.text = text
	_name_note.add_theme_color_override("font_color", colour)


## Start is on once the name follows the rule and an email is typed (the
## server has the last word on both).
func _refresh_start() -> void:
	if _start == null:
		return
	var name_ok := Account.username_problem(Account.clean_name(_name.text)) == ""
	_start.disabled = _working or not name_ok or not _email.text.strip_edges().contains("@")


# ---------- starting ----------

func _create() -> void:
	if _working or _start.disabled:
		return
	_working = true
	_refresh_start()
	_say("Making your keeper...")
	var reply: NetReply
	if App.account.signed_in():
		# The account exists already (its name was taken at the last moment).
		reply = await App.account.set_profile(_name.text, _avatar)
	else:
		reply = await App.account.create_account(_email.text.strip_edges(), _name.text, _avatar)
	if not is_inside_tree():
		return
	_working = false
	_refresh_start()
	if reply.ok():
		UiFeedback.reward()
		App.router.go(_then)
		return
	_offline.visible = reply.status == NetReply.UNAVAILABLE or reply.message == Account.SERVER_NOT_READY
	_say("")
	if reply.message == Account.NAME_TAKEN:
		_checked = ""
		_note("✗ " + Account.NAME_TAKEN, Palette.BAD)
		App.report(reply, "Username taken")
	elif reply.status == NetReply.UNAVAILABLE:
		App.report(NetReply.unavailable("Check your internet and try again, or start offline and make your keeper later."))
	elif reply.message == Account.SERVER_NOT_READY:
		App.report(reply, "Sign-up isn't open yet")
	else:
		App.report(reply, "Couldn't make your keeper")


## No connection: play now as a guest. The look and name stay on the phone
## (offline, unchecked) and the welcome comes back next launch.
func _start_offline() -> void:
	if Account.username_problem(Account.clean_name(_name.text)) == "":
		await App.account.set_profile(_name.text, _avatar)
	App.welcome_later = true
	App.router.go(_then)


func _sign_in() -> void:
	App.router.go(App.ACCOUNT, {"mode": "sign_in", "back": App.TITLE})


func _say(text: String) -> void:
	_status.text = text


func _heading(text: String) -> Label:
	return UiTheme.label(text, Fonts.HEADING - 4, Palette.INK, true, 700)


func _link(text: String, on_press: Callable) -> Button:
	return TextLink.new(text, on_press)
