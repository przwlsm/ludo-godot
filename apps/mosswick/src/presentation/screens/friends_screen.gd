extends Control
## Friends: invite friends for hint lamps (your code, Share, how many have
## joined), enter a friend's code (an invite or a challenge, typed or pasted),
## and how challenges work. Layout and taps only: App.invites does the work
## and the server decides every reward.

var _frame: HubFrame
var _back_to := ""
var _status: Label
var _field: TextField
var _working := false


func setup(params: Dictionary) -> void:
	var back: Variant = params.get("back", "")
	_back_to = back if back is String and App.SCREENS.has(back) else ""


func _ready() -> void:
	_frame = HubFrame.new("Friends", "", true)
	_frame.header.back_pressed.connect(go_back)
	_frame.header.lamps_pressed.connect(func() -> void: App.router.go(App.MARKET))
	add_child(_frame)
	App.invites.changed.connect(_rebuild)
	_rebuild()
	_frame.rise_in()
	if App.invites.signed_in():
		await App.invites.refresh()
		if is_inside_tree():
			await App.invites.collect()


func _exit_tree() -> void:
	if App.invites.changed.is_connected(_rebuild):
		App.invites.changed.disconnect(_rebuild)


func go_back() -> void:
	if _frame != null and _frame.close_sheet():
		return
	App.router.go(_back_to if _back_to != "" else App.VILLAGE)


# ---------- building ----------

func _rebuild() -> void:
	if _working:
		return
	var typed := _field.text if _field != null and is_instance_valid(_field) else ""
	for child in _frame.body.get_children():
		child.queue_free()
	_frame.body.add_child(_invite_card())
	_frame.body.add_child(_code_card())
	_frame.body.add_child(_challenge_card())
	_status = UiTheme.label("", Fonts.SMALL, Palette.INK_SOFT, false, 700)
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.accessibility_live = AccessibilityServer.LIVE_ASSERTIVE
	_frame.body.add_child(_status)
	_field.text = typed


func _invite_card() -> PanelContainer:
	var invites := App.invites
	var rules := invites.rules()
	var column := _card("Invite friends, get lamps")
	column.add_child(_text("When a friend joins with your code and solves %d levels, you both get %d hint lamps. Up to %d friends." % [rules.solves_needed, rules.inviter_lamps, rules.max_friends]))
	if not invites.configured():
		column.add_child(_text("Invites open with accounts in a coming update."))
	elif not invites.signed_in():
		column.add_child(_text("Your invite code comes with a free account, which also backs up your village."))
		column.add_child(_button("Make a free account", Tones.SKY, "user", func() -> void: App.router.go(App.ACCOUNT, {"back": App.FRIENDS})))
	elif invites.my_code() == "":
		column.add_child(_text("Fetching your invite code..."))
	else:
		column.add_child(_code_row(invites.my_code()))
		var friends: int = invites.info.get("friends", 0)
		var meter := Meter.new(clampf(float(friends) / maxf(1.0, rules.max_friends), 0.0, 1.0), Palette.HONEY_DARK)
		column.add_child(meter)
		var waiting: int = invites.info.get("waiting", 0)
		var line := "%d of %d friends joined" % [mini(friends, rules.max_friends), rules.max_friends]
		if waiting > 0:
			line += " · %d still on their first levels" % waiting
		column.add_child(_text(line))
		if friends >= rules.max_friends:
			column.add_child(_text("That's every invite reward. Thank you for growing Mosswick!"))
		column.add_child(_button("Share invite", Tones.LEAF, "share", _share_invite))
	return column.get_parent() as PanelContainer


func _code_row(code: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var box := Card.panel(Card.warm(18))
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var label := UiTheme.label(_spaced(code), Fonts.TITLE, Palette.WOOD, true, 700)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.accessibility_name = "Your invite code: %s" % _spaced(code)
	box.add_child(label)
	row.add_child(box)
	row.add_child(TextLink.new("Copy", func() -> void:
		ShareSheet.copy(code)
		_say("Code copied.")))
	return row


func _code_card() -> PanelContainer:
	var invites := App.invites
	var column := _card("Got a code from a friend?")
	column.add_child(_text("Enter a friend's code to join them (or add them as a friend), or a challenge code to race them on the same puzzle."))
	_field = TextField.new("Friend's code", TextField.Kind.TEXT, "K7P2QX or V12-95", 40)
	_field.input.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	_field.submitted.connect(func(_t: String) -> void: _use_code())
	column.add_child(_field)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.add_child(TextLink.new("Paste", func() -> void: _field.text = ShareSheet.paste().strip_edges().left(200)))
	var use := _button("Use code", Tones.FOREST, "check", _use_code)
	use.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(use)
	column.add_child(row)
	if invites.pending_code() != "":
		column.add_child(_text("Code %s is saved. Make a free account to use it: solve %d levels and you both get lamps." % [invites.pending_code(), invites.rules().solves_needed]))
	elif invites.info.get("joined_paid", false):
		column.add_child(_text("You joined with a friend's code and collected your welcome lamps."))
	elif invites.info.get("joined", false):
		column.add_child(_text("You joined with a friend's code. Solve %d levels and verify your email (Account) and you both get lamps." % invites.rules().solves_needed))
	return column.get_parent() as PanelContainer


func _challenge_card() -> PanelContainer:
	var column := _card("Challenge a friend")
	column.add_child(_text("Solve any level, then tap Challenge on the result card. Your friend gets the same puzzle and your time to beat."))
	return column.get_parent() as PanelContainer


func _card(title: String) -> VBoxContainer:
	var card := Card.panel(Card.cream(28))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	card.add_child(column)
	var heading := UiTheme.label(title, Fonts.HEADING - 2, Palette.INK, true, 700)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(heading)
	return column


func _text(text: String) -> Label:
	var label := UiTheme.label(text, Fonts.SMALL + 1, Palette.INK_SOFT, false, 600)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _button(text: String, tone: int, icon: String, on_press: Callable) -> CandyButton:
	var button := CandyButton.new(text, tone, icon, 96)
	button.font_size = Fonts.BODY + 2
	button.pressed.connect(on_press)
	return button


# ---------- actions ----------

func _share_invite() -> void:
	_say(ShareCopy.send(ShareCopy.invite(App.invites.my_code())))


func _use_code() -> void:
	if _working:
		return
	var text := _field.text
	var challenge := Challenge.parse(text)
	if challenge != null:
		if not App.play_challenge(challenge):
			_say("That challenge's puzzle isn't in this version of Mosswick. Update the game and try again.")
		return
	_working = true
	_say("One moment...")
	var reply: NetReply = await App.invites.enter(text)
	_working = false
	if not is_inside_tree():
		return
	_rebuild()
	if not reply.ok():
		_say("")
		App.report(reply, "That code didn't work" if reply.status == NetReply.REFUSED else "")
	elif reply.data.get("pending", false):
		_say("Saved! Make a free account to use it.")
	elif reply.data.has("friend"):
		_say(("%s is now your friend. Compare daily times on the Daily screen." if reply.data.get("new", false) else "%s is already your friend.") % reply.data.friend)
		UiFeedback.reward()
	elif reply.data.get("paid", false):
		_say("You're in! Your welcome lamps are here.")
	else:
		_say("You're in! Solve %d levels and verify your email, and you both get %d lamps." % [App.invites.rules().solves_needed, App.invites.rules().friend_lamps])
		UiFeedback.reward()


## "K7P2QX" -> "K 7 P 2 Q X": easier to read out and copy by hand.
static func _spaced(code: String) -> String:
	var out := PackedStringArray()
	for i in code.length():
		out.append(code[i])
	return " ".join(out)


func _say(text: String) -> void:
	if text != "" and _status != null and is_instance_valid(_status):
		_status.text = text
