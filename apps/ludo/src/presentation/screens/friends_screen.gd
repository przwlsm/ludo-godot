extends Control
## Friends: search by username or id and send a request with +; the live
## challenge card; then Friends, Requests and Sent. A friend who is online
## can be challenged; that starts a table on this phone with them seated
## (online challenges arrive with online play). Requests can be accepted or
## declined; sent requests wait as Pending.

var _tabs: Segmented
var _list: VBoxContainer
var _search: LineEdit
var _tab := 0


func _ready() -> void:
	var column := ScreenKit.tab_page(self, App.FRIENDS)
	column.add_child(Kit.header("Friends", "avatar", func() -> void: App.router.go(App.PROFILE), _open_menu))
	column.add_child(_search_bar())
	var content := ScreenKit.scroller(column, 14)
	var challenge := App.friends.live_challenge()
	var parts: Array = []
	if not challenge.is_empty():
		var card := _challenge_card(challenge)
		content.add_child(card)
		parts.append(card)
	_tabs = Segmented.new(["Friends", "Requests", "Sent"], 0, "underline", [], 64)
	_tabs.changed.connect(func(i: int) -> void:
		_tab = i
		_paint()
	)
	content.add_child(_tabs)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 0)
	content.add_child(_list)
	parts.append_array([_tabs, _list])
	_paint()
	Kit.reveal(parts)
	App.friends.changed.connect(_paint)


func go_back() -> void:
	App.router.go(App.HOME)


func _search_bar() -> Control:
	var panel := PanelContainer.new()
	var box := UiTheme.card(Palette.SURFACE, 26, 0, Palette.BORDER)
	box.content_margin_left = 22
	box.content_margin_right = 10
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	panel.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	var glass := Icon.new("search", 30, Palette.SUBTLE)
	glass.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(glass)
	_search = LineEdit.new()
	_search.placeholder_text = "Search username or User ID"
	_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search.add_theme_font_size_override("font_size", 22)
	_search.add_theme_color_override("font_color", Palette.TEXT)
	_search.add_theme_color_override("font_placeholder_color", Palette.SUBTLE)
	_search.add_theme_color_override("caret_color", Palette.BRAND)
	for state in ["normal", "focus"]:
		_search.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_search.text_changed.connect(func(_t: String) -> void: _paint())
	_search.text_submitted.connect(func(_t: String) -> void: _add_friend())
	row.add_child(_search)
	var add := PressButton.new("", "secondary", "plus", 64, 24)
	add.custom_minimum_size = Vector2(64, 64)
	add.radius = 18.0
	add.set_kind("secondary")
	add.pressed.connect(_add_friend)
	row.add_child(add)
	return panel


func _add_friend() -> void:
	var name := _search.text.strip_edges()
	if name == "":
		_search.grab_focus()
		ScreenKit.toast(self, "Type a username to add", "person")
		return
	if App.friends.send_request(name):
		_search.text = ""
		App.feedback.reward()
		ScreenKit.toast(self, "Request sent to %s" % name, "check")
		_tabs.select(2)
	else:
		ScreenKit.toast(self, "%s is already on your list" % name, "person")


func _challenge_card(challenge: Dictionary) -> Control:
	var card := CardButton.new(Palette.NAVY_HERO_TOP, 22, Palette.NAVY_HERO_BOTTOM, 30)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	var art := Control.new()
	art.custom_minimum_size = Vector2(96, 96)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect(func() -> void:
		Smooth.rounded_rect(art, Rect2(Vector2.ZERO, art.size), 26, Color(1, 1, 1, 0.08))
		var image := Art.texture("pawn_red")
		if image != null:
			art.draw_texture_rect(image, Rect2(Vector2(18, 10), Vector2(60, 80)), false)
	)
	row.add_child(art)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	texts.add_child(Kit.caps("Live challenge", Palette.GOLD, 13))
	var friend: Dictionary = challenge.from
	texts.add_child(UiTheme.label("%s wants to play!" % friend.name.split(" ")[0], UiTheme.BODY - 1, Palette.EMERALD_TEXT, 700))
	texts.add_child(Kit.body("%s · %d players" % [challenge.mode, challenge.players], 19, Palette.EMERALD_MUTED))
	var join := PressButton.new("Join", "primary", "", 62, UiTheme.CAPTION)
	join.custom_minimum_size.x = 104
	join.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	join.pressed.connect(func() -> void: _challenge(friend))
	row.add_child(join)
	card.pressed.connect(func() -> void: _challenge(friend))
	return card


func _paint() -> void:
	if _list == null:
		return
	_tabs.badges = [App.friends.friends().size(), App.friends.requests().size(), 0]
	_tabs.queue_redraw()
	for child in _list.get_children():
		child.queue_free()
	var people: Array = [App.friends.friends(), App.friends.requests(), App.friends.sent()][_tab]
	var query := _search.text.strip_edges().to_lower() if _search != null else ""
	if query != "":
		people = people.filter(func(f: Dictionary) -> bool: return f.name.to_lower().contains(query) or f.id.contains(query))
	if people.is_empty():
		var empty := Kit.body(["No friends match that search.", "No requests right now.", "Requests you send wait here."][_tab] if query != "" or _tab > 0 else "Add friends by their username above.", 22, Palette.SUBTLE, true)
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.custom_minimum_size.y = 140
		empty.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_list.add_child(empty)
		return
	for friend: Dictionary in people:
		_list.add_child(_person(friend))


func _person(friend: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.custom_minimum_size.y = 112
	var online: bool = friend.status == FriendDirectory.ONLINE
	var avatar := Kit.avatar(friend.name, 74, false)
	var status_color := {FriendDirectory.ONLINE: Palette.GREEN_FILL, FriendDirectory.IN_GAME: Palette.GREEN_FILL, FriendDirectory.AWAY: Palette.GOLD, FriendDirectory.OFFLINE: Color(0, 0, 0, 0)}
	var dot: Color = status_color.get(friend.status, Color(0, 0, 0, 0))
	if _tab == 0 and dot.a > 0.0:
		avatar.draw.connect(func() -> void:
			Smooth.circle(avatar, Vector2(68, 68), 9, Palette.PAGE_TOP)
			Smooth.circle(avatar, Vector2(68, 68), 6, dot)
		)
	row.add_child(avatar)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	row.add_child(texts)
	texts.add_child(UiTheme.label(friend.name, UiTheme.BODY - 2, Palette.TEXT, 700))
	texts.add_child(Kit.body(FriendDirectory.status_text(friend.status) if _tab == 0 else ("Wants to be friends" if _tab == 1 else "Pending"), 19))
	match _tab:
		0:
			if online:
				var challenge := PressButton.new("Challenge", "outline", "", 60, 17)
				challenge.custom_minimum_size.x = 150
				challenge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				challenge.pressed.connect(func() -> void: _challenge(friend))
				row.add_child(challenge)
			else:
				var more := PressButton.new("", "outline", "more", 60, 22)
				more.custom_minimum_size = Vector2(60, 60)
				more.radius = 16.0
				more.set_kind("outline")
				more.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				more.pressed.connect(func() -> void: _friend_menu(friend))
				row.add_child(more)
		1:
			for spec in [["", "danger", "close", func() -> void: App.friends.decline(friend.id)], ["", "secondary", "check", func() -> void:
				App.friends.accept(friend.id)
				App.feedback.reward()
				ScreenKit.toast(self, "%s is now your friend" % friend.name, "check")]]:
				var button := PressButton.new(spec[0], spec[1], spec[2], 60, 22)
				button.custom_minimum_size = Vector2(60, 60)
				button.radius = 16.0
				button.set_kind(spec[1])
				button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				button.pressed.connect(spec[3])
				row.add_child(button)
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 0)
	wrap.add_child(row)
	var line := ColorRect.new()
	line.color = Palette.LINE
	line.custom_minimum_size.y = 1.5
	wrap.add_child(line)
	return wrap


## A challenge seats the friend at a pass-and-play table on this phone.
func _challenge(friend: Dictionary) -> void:
	App.router.go(App.MATCH, {"mode": "friends", "friend": friend.name})


func _friend_menu(friend: Dictionary) -> void:
	var sheet := Sheet.new(friend.name)
	sheet.add(Kit.body("%s · %s" % [FriendDirectory.status_text(friend.status), "@" + friend.id], 22, Palette.SUBTLE))
	var play := CtaButton.new("Play on this phone", "secondary", true, 88)
	play.pressed.connect(func() -> void:
		sheet.close()
		_challenge(friend)
	)
	sheet.add(play)
	add_child(sheet)


func _open_menu() -> void:
	Sheet.text_page(self, "Friends", [
		["Playing together", "Challenge a friend to start a table on this phone, passing it round on each turn."],
		["Online", "Live challenges and online status arrive with online play. Requests you send wait in Sent until then."],
	])
