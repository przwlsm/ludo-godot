class_name FriendTimes
extends PanelContainer
## "Friends today" on the Daily screen: you and your friends on today's
## daily puzzle, fastest first. Loads by itself; asks guests to sign in and
## lonely players to invite someone.

var _column: VBoxContainer
var _day: int


func _init(day: int) -> void:
	_day = day
	add_theme_stylebox_override("panel", Card.cream(26))
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 12)
	add_child(_column)
	_column.add_child(UiTheme.label("Friends today", Fonts.HEADING - 2, Palette.INK, true, 700))
	if not App.account.signed_in():
		_column.add_child(_text("Sign in, then add friends, to compare your daily times."))
		_column.add_child(_button("Sign in or make an account", Tones.SKY, "user", func() -> void: App.router.go(App.ACCOUNT, {"back": App.DAILY})))
		return
	_column.add_child(_text("Loading times..."))
	ready.connect(_load, CONNECT_ONE_SHOT)


func _load() -> void:
	var reply: NetReply = await App.daily_friends.board(_day)
	if not is_inside_tree():
		return
	for child in _column.get_children().slice(1):
		child.queue_free()
	if not reply.ok():
		_column.add_child(_text(reply.message))
		return
	var times: Array = reply.data.times
	if int(reply.data.friends) == 0:
		_column.add_child(_text("No friends yet. Share your code and race each other on the daily."))
		_column.add_child(_button("Invite a friend", Tones.HONEY, "friends", func() -> void: App.router.go(App.FRIENDS, {"back": App.DAILY})))
	if times.is_empty():
		_column.add_child(_text("Nobody has solved today's puzzle yet. Be the first!"))
		return
	var rank := 0
	for row: Dictionary in times:
		rank += 1
		_column.add_child(_row(rank, row))
	if not App.daily.is_solved(_day):
		_column.add_child(_text("Solve today's puzzle to join the board."))


func _row(rank: int, row: Dictionary) -> PanelContainer:
	var card := Card.panel(Card.warm(14) if not row.me else Card.pill(Palette.LEAF.lightened(0.6), 18, 12))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	card.add_child(line)
	var place := UiTheme.label(str(rank), Fonts.BODY + 2, StarRow.GOLD_DARK if rank == 1 else Palette.INK_SOFT, true, 700)
	place.custom_minimum_size.x = 40
	line.add_child(place)
	var avatar := AvatarButton.new(row.avatar, 64)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar.focus_mode = Control.FOCUS_NONE
	line.add_child(avatar)
	var name_label := UiTheme.label("You" if row.me else (row.name if row.name != "" else "A friend"), Fonts.BODY, Palette.INK, false, 800)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var who := VBoxContainer.new()
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_theme_constant_override("separation", 0)
	who.add_child(name_label)
	if row.get("title", "") != "":
		who.add_child(Chip.new(Account.TITLES[row.title], "star", StarRow.GOLD_DARK, Palette.INK_ON_DARK, Fonts.TINY - 4, true))
	line.add_child(who)
	line.add_child(UiTheme.label(Challenge.time_text(row.seconds), Fonts.BODY + 2, Palette.FOREST, true, 700))
	card.accessibility_name = "%d. %s, %s" % [rank, name_label.text, Challenge.time_text(row.seconds)]
	return card


func _text(text: String) -> Label:
	var label := UiTheme.label(text, Fonts.SMALL + 1, Palette.INK_SOFT, false, 600)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _button(text: String, tone: int, icon: String, on_press: Callable) -> CandyButton:
	var button := CandyButton.new(text, tone, icon, 88)
	button.font_size = Fonts.BODY
	button.pressed.connect(on_press)
	return button
