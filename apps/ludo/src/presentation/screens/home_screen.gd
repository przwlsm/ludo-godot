extends Control
## Play: the lobby from the Royal Ludo Champions design. Under the top bar: a
## fair-dice ribbon; the Weekly League banner; Lucky Spin, the 7-day streak and
## the Royal Pass as three small cards; the rule set as chips; the Quick Match
## hero card (table formation and a gold Start Battle); Royal Road Cups and
## Teams 2v2 side by side; then "Local & Social Play": Vs Computer with its
## difficulty, Pass & Play, Friends, and today's missions.

## The rule chips: [variant, label, icon].
const RULES := [
	[GameVariant.CLASSIC, "Classic (4 Home)", "check_circle"],
	[GameVariant.QUICK1, "Quick (1 Home)", "bolt"],
	[GameVariant.QUICK2, "Quick (2 Home)", "bolt"],
	[GameVariant.KILL, "Kill & Go", "swords"],
	[GameVariant.POINTS, "Points", "timer"],
]
## The table formations: [label, players, rule override].
const TABLES := [["2 Players", 2, ""], ["3 Players", 3, ""], ["4 Players", 4, ""], ["2v2 Duo", 4, "teams"]]

var _rule := 0
var _table := 0
var _difficulty := 1
var _chips: Array[Control] = []


func _ready() -> void:
	var content := ScreenKit.page_scroller(HubFrame.body(self, App.HOME))
	var parts: Array = [
		_ribbon(),
		_league(),
		_daily_cards(),
		_rules(),
		_quick_match(),
		_cups_and_teams(),
		_local_play(),
		_missions(),
	]
	for part in parts:
		content.add_child(part)
	Kit.reveal(parts)


func go_back() -> void:
	get_tree().quit()


# ---------- ribbon and league ----------

## "Fair dice": the rolls really come from the phone's cryptographic random
## source, with every face equally likely.
func _ribbon() -> Control:
	var panel := PanelContainer.new()
	var box := UiTheme.card(Color(Palette.LOW, 0.95), UiTheme.PILL, 6)
	box.content_margin_left = 22
	box.content_margin_right = 22
	box.content_margin_top = 11
	box.content_margin_bottom = 11
	panel.add_theme_stylebox_override("panel", box)
	var row := Kit.hbox(7)
	panel.add_child(row)
	var shield := Symbol.new("verified_user", 30, Palette.GOLD_DIM)
	row.add_child(shield)
	var line := Royal.caps("Fair dice · cryptographic rolls", UiTheme.LABEL_SM, Palette.SECONDARY)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.clip_text = true
	line.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(line)
	var dot := Control.new()
	dot.custom_minimum_size = Vector2(11, 11)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.draw.connect(func() -> void: Smooth.circle(dot, dot.size / 2.0, 5.5, Palette.GOLD_DIM))
	row.add_child(dot)
	row.add_child(Royal.head("Fair", UiTheme.LABEL_SM, Palette.ON_VARIANT, 800))
	if not App.preferences.get_flag("reduced_motion"):
		var pulse := shield.create_tween().set_loops()
		pulse.tween_property(shield, "modulate:a", 0.5, 1.0)
		pulse.tween_property(shield, "modulate:a", 1.0, 1.0)
	return panel


## The Weekly League: division and rank, days left, points for a win, and the
## blue Standings button.
func _league() -> Control:
	var card := CardButton.new(Palette.HIGH, 22, Palette.HIGH, UiTheme.RADIUS_XL, 0.0)
	card.glow(Vector2(1, 1), Vector2(-60, -50), 150, Color(Palette.PRIMARY, 0.12))
	card.pressed.connect(func() -> void: App.router.go(App.TOURNAMENT))
	var row := Kit.hbox(22, true)
	card.add_child(row)
	var medal := Control.new()
	medal.custom_minimum_size = Vector2(89, 89)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	medal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rank := App.tournament.rank()
	medal.draw.connect(func() -> void:
		var rect := Rect2(Vector2.ZERO, medal.size)
		Smooth.rounded_rect(medal, rect, 30, Palette.HIGHEST)
		Textures.draw_at(medal, Textures.soft(), rect.get_center(), 40, Color(Palette.GOLD_DIM, 0.35))
		Symbol.paint(medal, "military_tech", rect.get_center(), 52, Palette.GOLD_DIM, true)
		var tag := Rect2(Vector2(medal.size.x - 40, medal.size.y - 24), Vector2(46, 28))
		Smooth.rounded_rect(medal, tag, 14, Palette.TERTIARY_C)
		ScreenKit.centered_text(medal, "#%d" % rank, tag.get_center(), 17, Palette.ON_TERTIARY_C, UiTheme.display_font(800))
	)
	row.add_child(medal)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 4)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var league := WeeklyTournament.division_name(App.tournament.state.division)
	var title := Royal.caps("%s League" % league, UiTheme.LABEL_MD, Palette.PRIMARY_FIXED)
	texts.add_child(Royal.icon_label("stars", title, Palette.SKY, 26, false, 10))
	(texts.get_child(0) as HBoxContainer).move_child(title, 0)
	var facts := Kit.hbox(15, true)
	texts.add_child(facts)
	var days := App.tournament.days_left()
	var left := UiTheme.label("Time left: %s" % ("%dd" % days if days > 0 else "today"), UiTheme.BODY_SM, Palette.ON_VARIANT)
	left.clip_text = true
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.add_child(left)
	facts.add_child(Royal.head("Win: +%d Pts" % WeeklyTournament.WIN_POINTS, UiTheme.BODY_SM, Palette.GOLD_DIM, 700))
	var standings := PressButton.new("Standings", "secondary", "", 63, UiTheme.LABEL_SM)
	standings.radius = 31.0
	standings.set_kind("secondary")
	standings.custom_minimum_size.x = 168
	standings.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	standings.append(Symbol.new("arrow_forward", 26, Palette.ON_PRIMARY_C))
	standings.pressed.connect(func() -> void: App.router.go(App.TOURNAMENT))
	row.add_child(standings)
	return card


# ---------- spin, gift, pass ----------

func _daily_cards() -> Control:
	var grid := Kit.hbox(15)
	var profiles := App.profiles
	var free := profiles.next_spin_cost() == LuckySpin.FREE
	var spin_line := "Free roll!" if free else ("%d left today" % profiles.spins_left() if profiles.spins_left() > 0 else "Tomorrow")
	var spin := Cards.mini("toys", Palette.GOLD_DIM, Palette.SECONDARY_C, "Lucky Spin", spin_line, Palette.GOLD_DIM, "", free)
	spin.pressed.connect(_open_earn)
	grid.add_child(spin)
	var gift_day := profiles.gift_calendar_day()
	var gift := DailyGift.reward(gift_day, profiles.is_club())
	var gift_line := "+%s coins" % CurrencyChip.format(gift.coins) if profiles.gift_available() else "Claimed"
	var streak_card := Cards.mini("calendar_month", Palette.SKY, Palette.PRIMARY, "Daily Gift", gift_line, Palette.SKY, "D%d" % gift_day)
	streak_card.pressed.connect(_open_earn)
	grid.add_child(streak_card)
	var profile := App.profiles.profile
	var tier := RoyalPass.tier_reached(profile.pass_xp)
	var into := RoyalPass.xp_into_tier(profile.pass_xp)
	var pass_card := Cards.mini("workspace_premium", Palette.TERTIARY, Palette.TERTIARY_C, "Royal Pass", "%d / %d XP" % [into, RoyalPass.TIER_XP], Palette.ON_VARIANT, "", false, float(into) / RoyalPass.TIER_XP)
	pass_card.pressed.connect(func() -> void: App.router.go(App.PASS))
	grid.add_child(pass_card)
	return grid


# ---------- rules and quick match ----------

func _rules() -> Control:
	var column := Kit.vbox(7)
	column.add_child(Royal.section("Gameplay Ruleset", "All rules", Palette.GOLD_DIM, "tune", func() -> void: App.router.go(App.MATCH, {"mode": "computer"})))
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.custom_minimum_size = Vector2(0, 66)
	column.add_child(scroll)
	var row := Kit.hbox(7)
	scroll.add_child(row)
	for i in RULES.size():
		var chip := _chip(i)
		_chips.append(chip)
		row.add_child(chip)
	return column


## A rule chip: gold with a tick when picked, dark otherwise.
func _chip(i: int) -> Control:
	var spec: Array = RULES[i]
	var label: String = spec[1]
	var font := UiTheme.display_font(800)
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.LABEL_SM).x + 22 + 30 + 8 + 22
	var chip := Control.new()
	chip.custom_minimum_size = Vector2(width, 60)
	chip.mouse_filter = Control.MOUSE_FILTER_STOP
	chip.draw.connect(func() -> void:
		var on := i == _rule
		var rect := Rect2(Vector2.ZERO, chip.size)
		if on:
			Smooth.rounded_rect(chip, Rect2(rect.position + Vector2(0, 3), rect.size), 30, Color(0, 0, 0, 0.35))
		Smooth.rounded_rect(chip, rect, 30, Palette.SECONDARY_C if on else Palette.CONTAINER)
		var ink := Palette.ON_SECONDARY_C if on else Palette.ON_VARIANT
		var icon: String = "check_circle" if on else spec[2]
		Symbol.paint(chip, icon, Vector2(22 + 15, rect.size.y / 2.0), 26, ink)
		chip.draw_string(font, Vector2(22 + 30 + 8, rect.size.y / 2.0 + 7), label, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.LABEL_SM, ink)
	)
	chip.gui_input.connect(func(event: InputEvent) -> void:
		var tap := event as InputEventMouseButton
		if tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT and _rule != i:
			_rule = i
			App.feedback.tap()
			for c in _chips:
				c.queue_redraw()
	)
	return chip


## Quick Match: the hero card with the dice badge, the table formation and the
## gold Start Battle.
func _quick_match() -> Control:
	var card := CardButton.new(Palette.HIGH, 30, Palette.LOW, UiTheme.RADIUS_XL, 0.0)
	card.enabled = false
	card.glow(Vector2(1, 0), Vector2(-60, 60), 260, Color(Palette.SECONDARY_C, 0.2))
	card.glow(Vector2(0, 1), Vector2(70, -70), 210, Color(Palette.PRIMARY_C, 0.25))
	var column := Kit.vbox(22)
	card.add_child(column)
	var top := HBoxContainer.new()
	column.add_child(top)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 2)
	top.add_child(titles)
	titles.add_child(Royal.tag("Quick match", Palette.TERTIARY_C, Palette.ON_TERTIARY_C))
	titles.add_child(Royal.head("Play Online", UiTheme.HEAD_LG, Palette.ON_SURFACE, 800))
	titles.add_child(Royal.text("Instant matchmaking · Ranked arenas", UiTheme.BODY_SM))
	top.add_child(_dice_badge())
	var formation := Kit.vbox(11)
	formation.add_child(Royal.caps("Table formation", UiTheme.LABEL_SM, Palette.ON_VARIANT))
	var labels := []
	for t in TABLES:
		labels.append(t[0])
	var tables := PillToggle.new(labels, _table, 66)
	tables.changed.connect(func(i: int) -> void: _table = i)
	formation.add_child(tables)
	column.add_child(formation)
	column.add_child(_reward_row())
	var start := Royal.gold_button("Start Battle", "play_arrow", "flash_on")
	start.pressed.connect(_start_battle)
	column.add_child(start)
	return card


## The tilted dice badge: a tile running from electric blue through the
## bright surface to gold, a white dice, and a gold crown, glowing gently.
func _dice_badge() -> Control:
	var badge := Control.new()
	badge.custom_minimum_size = Vector2(148, 148)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.draw.connect(func() -> void:
		Textures.draw_at(badge, Textures.soft(), badge.size / 2.0, 92, Color(Palette.GOLD_DIM, 0.3))
	)
	var tile := ScreenKit.gradient_rect(Palette.PRIMARY_C, Palette.SECONDARY_C, 30)
	tile.size = Vector2(118, 118)
	tile.position = Vector2(15, 15)
	tile.pivot_offset = Vector2(59, 59)
	tile.rotation = deg_to_rad(6)
	badge.add_child(tile)
	var dice := Symbol.new("casino", 70, Palette.ON_PRIMARY_C, true, 10)
	dice.size = Vector2(118, 118)
	dice.position = Vector2(15, 15)
	dice.pivot_offset = Vector2(59, 59)
	dice.rotation = deg_to_rad(6)
	badge.add_child(dice)
	var crown := Symbol.new("crown", 44, Palette.GOLD_DIM, true, 8)
	crown.position = Vector2(104, -8)
	badge.add_child(crown)
	return badge


## What a win brings, on the dark inset row.
func _reward_row() -> Control:
	var panel := PanelContainer.new()
	var box := UiTheme.card(Color(Palette.HIGH, 0.6), UiTheme.RADIUS_LG, 0)
	box.set_content_margin_all(15)
	panel.add_theme_stylebox_override("panel", box)
	var row := Kit.hbox(15)
	panel.add_child(row)
	row.add_child(Cards.fact("monetization_on", Palette.GOLD_DIM, "Entry Fee", "Free", Palette.SECONDARY, false))
	var line := ColorRect.new()
	line.color = Color(Palette.OUTLINE_VARIANT, 0.4)
	line.custom_minimum_size = Vector2(2, 44)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)
	row.add_child(Cards.fact("trophy", Palette.SKY, "Winner Reward", "%d Coins" % OfflineReward.WIN_COINS, Palette.SKY, true))
	return panel


func _start_battle() -> void:
	var table: Array = TABLES[_table]
	var rule: String = table[2] if table[2] != "" else RULES[_rule][0]
	App.router.go(App.MATCH, {"mode": "online", "players": table[1], "rule": rule})


# ---------- cups and teams ----------

func _cups_and_teams() -> Control:
	var row := Kit.hbox(15)
	var thrones := App.profiles.profile.thrones.size()
	var cups := Cards.feature("emoji_events", Palette.GOLD_DIM, Palette.SECONDARY_C, Royal.tag("8 Halls", Palette.HIGHEST, Palette.SECONDARY, UiTheme.LABEL_SM, "", false),
		"Royal Road Cups", "Knockout bracket tournament", "workspace_premium", "%d of 8 thrones" % thrones, Palette.GOLD_DIM)
	cups.pressed.connect(func() -> void: App.router.go(App.CUPS))
	row.add_child(cups)
	var teams := Cards.feature("group_work", Palette.PRIMARY_FIXED, Palette.PRIMARY_C, Royal.tag("2v2", Palette.PRIMARY_C, Palette.ON_PRIMARY_C, UiTheme.LABEL_SM, "", false),
		"Teams 2v2", "You and a partner share the win", "shield", "Shared win", Palette.PRIMARY_FIXED)
	teams.pressed.connect(func() -> void: App.router.go(App.MATCH, {"mode": "computer", "rule": "teams"}))
	row.add_child(teams)
	return row


# ---------- local and social play ----------

func _local_play() -> Control:
	var column := Kit.vbox(15)
	column.add_child(Royal.section("Local & Social Play", "No Internet Needed", Palette.ON_VARIANT))
	column.add_child(_vs_computer())
	var row := Kit.hbox(15)
	var pass_play := Cards.small("devices", Palette.GOLD_DIM, "Pass & Play", "One phone, two to four players taking turns.", "Offline fun", Palette.SECONDARY, "sports_esports")
	pass_play.pressed.connect(func() -> void: App.router.go(App.MATCH, {"mode": "friends"}))
	row.add_child(pass_play)
	var friends := Cards.small("groups", Palette.SKY, "Friends", "Challenge someone from your friends list.", "Open list", Palette.SKY, "chevron_right")
	friends.pressed.connect(func() -> void: App.router.go(App.FRIENDS))
	row.add_child(friends)
	column.add_child(row)
	return column


## Vs Computer: the robot tile, the difficulty switch and two facts.
func _vs_computer() -> Control:
	var card := CardButton.new(Palette.CONTAINER, 22, Color.TRANSPARENT, UiTheme.RADIUS_XL, 0.0)
	card.pressed.connect(func() -> void: App.router.go(App.MATCH, {"mode": "computer", "difficulty": _difficulty, "rule": RULES[_rule][0]}))
	var column := Kit.vbox(15, true)
	card.add_child(column)
	var top := Kit.hbox(15, true)
	column.add_child(top)
	top.add_child(Royal.tile("smart_toy", Palette.PRIMARY, 74, Palette.HIGH, 44, false))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(texts)
	texts.add_child(Royal.head("Vs Computer", UiTheme.HEAD_SM, Palette.ON_SURFACE, 800))
	texts.add_child(Royal.text("Train offline against computer rivals", UiTheme.BODY_SM, Palette.ON_VARIANT, true))
	var level := PillToggle.new(["Casual", "Smart AI"], _difficulty, 56, 17, false)
	level.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	level.changed.connect(func(i: int) -> void: _difficulty = i)
	top.add_child(level)
	var facts := Kit.hbox(15, true)
	facts.add_child(Royal.info_chip("Opponents", "1 to 3 AI"))
	facts.add_child(Royal.info_chip("Board", "Classic cross", Palette.GOLD_DIM))
	column.add_child(facts)
	return card


## Today's missions, as the design's alert strip.
func _missions() -> Control:
	var card := CardButton.new(Palette.HIGH, 22, Palette.CONTAINER, UiTheme.RADIUS_XL, 0.0)
	card.pressed.connect(_open_earn)
	var row := Kit.hbox(15, true)
	card.add_child(row)
	row.add_child(Royal.tile("redeem", Palette.TERTIARY, 67, Color(Palette.TERTIARY_C, 0.3), 37, false, true))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 0)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	texts.add_child(Royal.caps("Daily missions", UiTheme.LABEL_SM, Palette.TERTIARY))
	texts.add_child(Royal.text(_earn_hint(), UiTheme.BODY_SM, Palette.ON_VARIANT))
	row.add_child(Symbol.new("verified", 33, Palette.GOLD_DIM))
	return card


func _earn_hint() -> String:
	var list := App.profiles.missions()
	var claimable := list.filter(func(m: Array) -> bool: return m[1] >= m[0].target and not m[2]).size()
	if claimable > 0:
		return "%d missions ready to claim" % claimable
	var done := list.filter(func(m: Array) -> bool: return m[2]).size()
	return "%d of %d done today · coins for each" % [done, list.size()]


func _open_earn() -> void:
	add_child(CoinsSheet.new(self))
