class_name FriendLeague
extends PanelContainer
## "This week's league" on the Daily screen: you and your friends ranked by
## daily puzzles solved this week (Monday to Sunday), then by total time.
## Loads by itself; shows nothing to guests (FriendTimes already asks them
## to sign in).

var _column: VBoxContainer
var _day: int


func _init(day: int) -> void:
	_day = day
	add_theme_stylebox_override("panel", Card.cream(26))
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", 12)
	add_child(_column)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_column.add_child(head)
	var title := UiTheme.label("This week's league", Fonts.HEADING - 2, Palette.INK, true, 700)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Chip.new("Resets Monday", "calendar", Palette.CARD_PEACH, Palette.ACCENT, Fonts.TINY))
	_column.add_child(_text("Loading the league..."))
	ready.connect(_load, CONNECT_ONE_SHOT)


func _load() -> void:
	var reply: NetReply = await App.daily_friends.week_board(_day)
	if not is_inside_tree():
		return
	for child in _column.get_children().slice(1):
		child.queue_free()
	if not reply.ok():
		_column.add_child(_text(reply.message))
		return
	var rows: Array = reply.data.rows
	if rows.is_empty():
		_column.add_child(_text("No daily puzzles solved this week yet. Solve today's to take first place!"))
		return
	var rank := 0
	for row: Dictionary in rows:
		rank += 1
		_column.add_child(_row(rank, row))
	if int(reply.data.friends) == 0:
		_column.add_child(_text("Invite friends to fill your league."))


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
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	line.add_child(texts)
	var name_label := UiTheme.label("You" if row.me else (row.name if row.name != "" else "A friend"), Fonts.BODY, Palette.INK, false, 800)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(name_label)
	if row.get("title", "") != "":
		texts.add_child(Chip.new(Account.TITLES[row.title], "star", StarRow.GOLD_DARK, Palette.INK_ON_DARK, Fonts.TINY - 4, true))
	texts.add_child(UiTheme.label("%s in all" % Challenge.time_text(row.seconds), Fonts.TINY, Palette.INK_SOFT, false, 700))
	var days := UiTheme.label("%d/7" % row.days, Fonts.BODY + 2, Palette.FOREST, true, 700)
	line.add_child(days)
	card.accessibility_name = "%d. %s, %d daily puzzles this week, %s in all" % [rank, name_label.text, row.days, Challenge.time_text(row.seconds)]
	return card


func _text(text: String) -> Label:
	var label := UiTheme.label(text, Fonts.SMALL + 1, Palette.INK_SOFT, false, 600)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
