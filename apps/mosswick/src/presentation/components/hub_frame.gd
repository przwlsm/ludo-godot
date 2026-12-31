class_name HubFrame
extends MarginContainer
## The frame every hub screen shares (Figma Village, Daily, Market, Journal):
## the header with the wallet, a scrolling body, and the bottom navigation
## with this screen's tab lit. Screens fill `body`.

var header: AppHeader
var body: VBoxContainer
var scroll: ScrollContainer
var nav: MainNav
var _sheet: Sheet
var _invites: Invites
var _achievements: Achievements
var _column: VBoxContainer
var _header_pad: MarginContainer
var _body_pad: MarginContainer
var _nav_pad: MarginContainer


var _tab := ""


## `tab` is the lit tab, or "" for a screen without the nav bar. `kicker`
## puts the title in a pill under a small word (see AppHeader).
func _init(title: String, tab: String, with_back := false, kicker := "") -> void:
	_tab = tab
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_theme_constant_override("margin_top", 28)
	add_theme_constant_override("margin_bottom", 28)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 22)
	add_child(column)
	_column = column
	_header_pad = _gutters()
	column.add_child(_header_pad)
	header = AppHeader.new(title, with_back, kicker)
	header.settings_pressed.connect(_open_settings)
	_header_pad.add_child(header)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	TouchScroll.enable(scroll)  # a swipe on a card scrolls too, not just the margins
	column.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 26)
	# The gutters are inside the scroller, so it never cuts a card's soft shadow.
	_body_pad = _gutters()
	_body_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_pad.mouse_filter = Control.MOUSE_FILTER_PASS
	scroll.add_child(_body_pad)
	_body_pad.add_child(body)
	if tab != "":
		nav = MainNav.new(tab)
		_nav_pad = _gutters()
		_nav_pad.add_child(nav)
		column.add_child(_nav_pad)


func _gutters() -> MarginContainer:
	var pad := MarginContainer.new()
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, int(Palette.GUTTER))
	return pad


## Lets the body run to the screen's edges (a full-width map); the header
## keeps its gutters. Body parts that need gutters bring their own.
func bleed() -> void:
	for side in ["left", "right"]:
		_body_pad.add_theme_constant_override("margin_" + side, 0)
	add_theme_constant_override("margin_bottom", 18)
	_column.add_theme_constant_override("separation", 0)
	_header_pad.add_theme_constant_override("margin_bottom", 16)


## A solid band behind the header, from the screen's top (over a painting
## that hangs behind the whole screen).
func band_header(color: Color) -> void:
	add_theme_constant_override("margin_top", 0)
	_header_pad.add_theme_constant_override("margin_top", 28)
	_header_pad.draw.connect(func() -> void:
		var side := get_viewport_rect().size.x  # past both edges of any window
		_header_pad.draw_rect(Rect2(Vector2(-side, -400), _header_pad.size + Vector2(side * 2.0, 400)), color))
	_header_pad.queue_redraw()


## A part that stays put under the scrolling body (a big PLAY).
func add_footer(part: Control) -> void:
	_column.add_child(part)
	if nav != null:
		_column.move_child(_nav_pad, -1)


## Rises the header, each body part and the nav in, one after another.
func rise_in() -> void:
	var parts: Array = [header]
	parts.append_array(body.get_children())
	if nav != null:
		parts.append(nav)
	Motion.rise_in(parts, 0.05)


## Closes the settings sheet if it is open. Screens call this first on back.
func close_sheet() -> bool:
	if _sheet != null and is_instance_valid(_sheet):
		_sheet.dismiss()
		return true
	return false


## Today's gift opens by itself once per launch; closed without collecting,
## it waits for the next launch instead of popping up on every screen.
static var _week_gift_offered := false


func _ready() -> void:
	# News (lamps from friends, achievements) shows on the next hub screen.
	_invites = App.invites
	_achievements = App.achievements
	_invites.gifted.connect(_on_news)
	_achievements.unlocked.connect(_on_news)
	_show_news.call_deferred()


func _exit_tree() -> void:
	if _invites != null and _invites.gifted.is_connected(_on_news):
		_invites.gifted.disconnect(_on_news)
	if _achievements != null and _achievements.unlocked.is_connected(_on_news):
		_achievements.unlocked.disconnect(_on_news)


func _on_news(_entries: Array) -> void:
	_show_news()


## One card at a time: today's gift first, then lamps from friends, then
## achievements. The next one waits until this one closes.
func _show_news() -> void:
	# A screen fading out leaves news to the one coming in.
	if not is_inside_tree() or get_parent() != App.router.current() or (_sheet != null and is_instance_valid(_sheet)):
		return
	if App.week_gifts.ready() and not _week_gift_offered:
		_week_gift_offered = true
		_open_week_gift()
		return
	var gifts := App.invites.take_unseen()
	if not gifts.is_empty():
		var gift_panel := GiftPanel.new(gifts)
		gift_panel.done.connect(close_sheet)
		_open(gift_panel)
		_sheet.closed.connect(_show_news.call_deferred)
		return
	var unlocked := App.achievements.take_unseen()
	if not unlocked.is_empty():
		var panel := AchievementPanel.new(unlocked)
		panel.done.connect(close_sheet)
		panel.outfit_pressed.connect(func() -> void: App.router.go(App.JOURNAL))
		panel.cabinet_pressed.connect(func() -> void: App.router.go(App.TROPHIES, {"back": _tab if _tab != "" else App.JOURNAL}))
		_open(panel)


## Today's gift calendar (also from the Village's "Gift ready" badge).
func open_week_gift() -> void:
	if _sheet != null and is_instance_valid(_sheet):
		return
	_open_week_gift()


func _open_week_gift() -> void:
	var panel := WeekGiftPanel.new(App.week_gifts.gifts(), App.week_gifts.step())
	var claimed := {}
	panel.collect_pressed.connect(func() -> void:
		claimed.merge(App.week_gifts.claim())
		panel.show_collected(claimed, App.ad_rewards.can_double_gift(claimed)))
	panel.double_pressed.connect(func() -> void:
		var extra: int = await App.ad_rewards.watch_to_double_gift(claimed)
		if not is_instance_valid(panel):
			return  # closed during the ad; the reward is already paid
		if extra > 0:
			panel.show_doubled(claimed, extra)
		else:
			panel.ad_failed()
			App.report_ad_failed())
	panel.done.connect(close_sheet)
	_open(panel)
	_sheet.closed.connect(_show_news.call_deferred)


func _open_settings() -> void:
	if _sheet != null and is_instance_valid(_sheet):
		return
	var panel := SettingsPanel.new()
	panel.done.connect(close_sheet)
	_open(panel)


func _open(content: Control) -> void:
	_sheet = Sheet.new(content)
	_sheet.closed.connect(func() -> void: _sheet = null)
	get_parent().add_child(_sheet)
