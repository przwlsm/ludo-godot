extends Control
## Cups: the Royal Road, from the Royal Ludo Champions design. The season card
## (days left, thrones won as a ring); the eight Tourney Halls in a sideways
## strip, the one in play (or up next) larger and gold; the bracket for that
## cup (two semi-finals and the grand final, with Enter Board Arena); the Royal
## Collection Room teaser; and the Weekly League. Every hall is its own
## four-player knockout of Quick 2 games; play any cup you can afford.

var _strip: ScrollContainer


func _ready() -> void:
	var content := ScreenKit.page_scroller(HubFrame.body(self, App.CUPS), 30, 30, 30, 59)
	var parts: Array = [_season(), _halls(), _bracket(), _collection(), _league()]
	for part in parts:
		content.add_child(part)
	Kit.reveal(parts)
	_scroll_to_featured.call_deferred()


func go_back() -> void:
	App.router.go(App.HOME)


func _busy() -> bool:
	return App.cups.active() and App.cups.bracket.stage() != CupBracket.DONE


func _state(hall: Dictionary) -> String:
	if _busy() and App.cups.bracket.hall_id == hall.id:
		return "active"
	if App.profiles.profile.thrones.get(hall.id, 0) > 0:
		return "won"
	return "open" if App.profiles.profile.coins >= hall.entry else "locked"


## The hall in play, else one not yet won that the player can afford, else
## one not yet won.
## "" when no cup is being played, else the round in play.
func _stage() -> String:
	if not _busy():
		return ""
	return "Semi-final" if App.cups.bracket.stage() == CupBracket.SEMI else "Final"


func _featured() -> Dictionary:
	if _busy():
		return Cups.hall(App.cups.bracket.hall_id)
	for hall: Dictionary in Cups.HALLS:
		if _state(hall) == "open":
			return hall
	for hall: Dictionary in Cups.HALLS:
		if _state(hall) != "won":
			return hall
	return Cups.HALLS[Cups.HALLS.size() - 1]


func _act(hall_id: String) -> void:
	if _busy():
		App.router.go(App.BRACKET)
		return
	var hall: Dictionary = Cups.hall(hall_id)
	var short: int = hall.entry - App.profiles.profile.coins
	if short > 0:
		add_child(CoinsSheet.new(self, short, hall.name))
		return
	if App.cups.active() and App.cups.bracket.stage() == CupBracket.DONE:
		App.cups.leave()
	if App.cups.enter(hall_id):
		App.feedback.reward()
		App.router.go(App.BRACKET)


static func _coins(value: int) -> String:
	return CurrencyChip.format(value)


# ---------- season ----------

## "Season N Cups", days left, the Royal Road title and the thrones ring.
func _season() -> Control:
	var card := CardButton.new(Palette.LOW, 30, Color.TRANSPARENT, UiTheme.RADIUS_LG, 0.0)
	card.glow(Vector2(1, 0), Vector2(-40, 40), 250, Color(Palette.SECONDARY_C, 0.1))
	card.glow(Vector2(0, 1), Vector2(40, -40), 250, Color(Palette.PRIMARY_C, 0.15))
	card.pressed.connect(func() -> void: App.router.go(App.ROAD))
	var column := Kit.vbox(15, true)
	card.add_child(column)
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	var season := Royal.tag("Season %d Cups" % App.profiles.season(), Palette.HIGH, Palette.SECONDARY, UiTheme.LABEL_SM, "military_tech")
	season.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(season)
	var days := App.profiles.season_days_left()
	top.add_child(Royal.tag("%dd left" % days, Palette.CONTAINER, Palette.ON_VARIANT, UiTheme.LABEL_SM, "timer", false))
	var row := Kit.hbox(15, true)
	column.add_child(row)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	var title := Royal.icon_label("workspace_premium", Royal.head("Royal Road", UiTheme.HEAD_LG, Palette.ON_SURFACE, 800), Palette.GOLD_DIM, 52, true, 7)
	title.move_child(title.get_child(1), 0)
	texts.add_child(title)
	texts.add_child(Royal.text("Ascend from Village Green to the legendary Hall of Legends", UiTheme.BODY_SM, Palette.ON_VARIANT, true))
	var won := App.profiles.profile.thrones.size()
	var ring := Control.new()
	ring.custom_minimum_size = Vector2(89, 89)
	ring.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.draw.connect(func() -> void:
		var c := ring.size / 2.0
		Smooth.circle(ring, c, 44, Palette.HIGH)
		Smooth.ring(ring, c, 33, 6, Palette.HIGHEST)
		if won > 0:
			ring.draw_arc(c, 33, -PI / 2.0, -PI / 2.0 + TAU * won / Cups.HALLS.size(), 48, Palette.SECONDARY_C, 6.5, true)
		ScreenKit.centered_text(ring, "%d/%d" % [won, Cups.HALLS.size()], c, 19, Palette.GOLD_DIM, UiTheme.display_font(800))
	)
	row.add_child(ring)
	return card


# ---------- halls ----------

func _halls() -> Control:
	var column := Kit.vbox(7)
	var head := HBoxContainer.new()
	column.add_child(head)
	var title := Royal.head("Tourney Halls", UiTheme.HEAD_SM, Palette.ON_SURFACE, 700)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var swipe := Royal.icon_label("arrow_forward", Royal.head("Swipe %d Halls" % Cups.HALLS.size(), UiTheme.LABEL_SM, Palette.SECONDARY, 700), Palette.SECONDARY, 26)
	swipe.move_child(swipe.get_child(1), 0)
	swipe.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(swipe)
	_strip = ScrollContainer.new()
	_strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	column.add_child(_strip)
	var row := Kit.hbox(22)
	_strip.add_child(Kit.pad(row, 0, 7, 0, 22))
	var featured: Dictionary = _featured()
	for i in Cups.HALLS.size():
		var hall: Dictionary = Cups.HALLS[i]
		var card := HallCards.featured(hall, i, _state(hall), _stage()) if hall.id == featured.id else HallCards.compact(hall, i, _state(hall))
		var id: String = hall.id
		card.pressed.connect(func() -> void: _act(id))
		row.add_child(card)
	return column


func _scroll_to_featured() -> void:
	var featured: Dictionary = _featured()
	var index := Cups.HALLS.find(featured)
	_strip.scroll_horizontal = maxi(0, index * (474 + 22) - 30)


# ---------- bracket ----------

## The bracket for the cup in play, or how the featured cup will run.
func _bracket() -> Control:
	var busy := _busy()
	var hall: Dictionary = _featured()
	var bracket: CupBracket = App.cups.bracket if busy else null
	var card := PanelContainer.new()
	var frame := UiTheme.card(Palette.LOW, UiTheme.RADIUS_LG, 12)
	frame.set_content_margin_all(30)
	card.add_theme_stylebox_override("panel", frame)
	var column := Kit.vbox(15)
	card.add_child(column)
	var head := Kit.hbox(7)
	column.add_child(head)
	if busy:
		head.add_child(_dot(Palette.TERTIARY_C))
	var title := Royal.head("%s Bracket" % hall.name, UiTheme.HEAD_SM, Palette.ON_SURFACE, 700)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(title)
	head.add_child(Royal.tag("4-Player KO", Palette.HIGH, Palette.SECONDARY, UiTheme.LABEL_SM, "", false))
	var rules := PanelContainer.new()
	var pill := UiTheme.card(Palette.CONTAINER, UiTheme.PILL, 0)
	pill.content_margin_left = 22
	pill.content_margin_right = 22
	pill.content_margin_top = 7
	pill.content_margin_bottom = 7
	rules.add_theme_stylebox_override("panel", pill)
	column.add_child(rules)
	var format := Royal.text("Quick 2 coins knockout · Winner takes the prize and gems · Runner-up refunded", UiTheme.BODY_SM, Palette.ON_VARIANT)
	format.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rules.add_child(Royal.icon_label("verified", format, Palette.GOLD_DIM, 30, false, 7))
	var names: Array[String] = ["You", "Rival", "Rival", "Rival"]
	if busy:
		names = bracket.names
	column.add_child(_semi(1, names[0], names[1], bracket, true))
	column.add_child(_semi(2, names[2], names[3], bracket, false))
	column.add_child(_final(hall, bracket))
	return card


func _dot(color: Color) -> Control:
	var dot := Control.new()
	dot.custom_minimum_size = Vector2(19, 19)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.draw.connect(func() -> void:
		Textures.draw_at(dot, Textures.soft(), dot.size / 2.0, 16.0, Color(color, 0.8))
		Smooth.circle(dot, dot.size / 2.0, 9.5, color)
	)
	return dot


## A semi-final: its status and the two players; the player's own has the
## gold Enter Board Arena button.
func _semi(number: int, left: String, right: String, bracket: CupBracket, yours: bool) -> Control:
	var box := PanelContainer.new()
	var style := UiTheme.card(Palette.CONTAINER, UiTheme.RADIUS, 0)
	style.set_content_margin_all(22)
	box.add_theme_stylebox_override("panel", style)
	var column := Kit.vbox(7)
	box.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	var label := Royal.caps("Semi-final %d" % number, UiTheme.LABEL_SM, Palette.PRIMARY if yours else Palette.OUTLINE)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(label)
	var winner := -1 if bracket == null else bracket.semi_winners[number - 1]
	var status := "Match ready" if yours else "Waiting"
	var status_color := Palette.GOLD_DIM if yours else Palette.ON_VARIANT
	if bracket == null:
		status = "Enter to play" if yours else "Rivals"
	elif winner >= 0:
		status = "%s won" % bracket.names[winner]
		status_color = Palette.MINT if winner == 0 else Palette.ON_VARIANT
	elif not yours:
		status = "Plays alongside"
	head.add_child(Royal.icon_label("check_circle" if winner >= 0 else "radio_button_unchecked", Royal.caps(status, UiTheme.LABEL_SM, status_color), status_color, 22, true))
	var grid := Kit.hbox(15)
	column.add_child(grid)
	var seat := (number - 1) * 2
	grid.add_child(_seat(left, seat, yours, winner))
	grid.add_child(_seat(right, seat + 1, false, winner))
	if yours and (bracket == null or bracket.stage() != CupBracket.DONE):
		var go := Royal.gold_button("Enter Board Arena", "play_arrow", "", 89, UiTheme.HEAD_SM, float(UiTheme.RADIUS))
		var hall_id: String = _featured().id
		go.pressed.connect(func() -> void: _act(hall_id))
		column.add_child(Royal.gap(7))
		column.add_child(go)
	return box


func _seat(name: String, seat: int, you: bool, winner: int) -> Control:
	var panel := PanelContainer.new()
	var style := UiTheme.card(Palette.HIGH if you else Palette.LOW, UiTheme.RADIUS, 0)
	style.set_content_margin_all(7)
	panel.add_theme_stylebox_override("panel", style)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.modulate.a = 0.55 if winner >= 0 and winner != seat else 1.0
	var row := Kit.hbox(7)
	panel.add_child(row)
	var fill: Color = Palette.TERTIARY_C if you else Palette.AVATARS[seat % Palette.AVATARS.size()]
	var badge := Control.new()
	badge.custom_minimum_size = Vector2(74, 74)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.draw.connect(func() -> void:
		Smooth.circle(badge, badge.size / 2.0, 37, fill)
		ScreenKit.centered_text(badge, "YOU" if you else Kit.initials(name), badge.size / 2.0, 20, Color.WHITE, UiTheme.display_font(700))
	)
	row.add_child(badge)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 0)
	row.add_child(texts)
	var label := Royal.head(App.profiles.profile.name if you else name, UiTheme.LABEL_MD, Palette.ON_SURFACE, 700)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(label)
	texts.add_child(Royal.text("You" if you else "Computer rival", UiTheme.BODY_SM, Palette.SECONDARY if you else Palette.ON_VARIANT))
	return panel


## The grand final: waiting for the semi winners, or who plays and who won.
func _final(hall: Dictionary, bracket: CupBracket) -> Control:
	var box := PanelContainer.new()
	var style := UiTheme.card(Palette.HIGHEST, UiTheme.RADIUS, 6)
	style.set_content_margin_all(22)
	box.add_theme_stylebox_override("panel", style)
	var row := Kit.hbox(22)
	box.add_child(row)
	row.add_child(Royal.tile("emoji_events", Palette.GOLD_DIM, 89, Color(Palette.SECONDARY_C, 0.2), 52, true, true))
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var title := UiTheme.label("Championship Grand Final", UiTheme.TITLE_MD, Palette.GOLD_DIM, 600)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.custom_minimum_size.x = 60
	texts.add_child(title)
	var line := "Awaiting semi-final winners · Prize %s coins" % _coins(hall.prize)
	var icon := "hourglass_top"
	if bracket != null and bracket.final_winner >= 0:
		line = "Champion: %s" % bracket.names[bracket.final_winner]
		icon = "workspace_premium"
	elif bracket != null and bracket.finalists().size() == 2:
		var f := bracket.finalists()
		line = "%s v %s · Prize %s coins" % [bracket.names[f[0]], bracket.names[f[1]], _coins(hall.prize)]
	texts.add_child(Royal.text(line, UiTheme.BODY_SM, Palette.ON_VARIANT, true))
	row.add_child(Symbol.new(icon, 44, Palette.OUTLINE))
	return box


# ---------- collection and league ----------

## The Royal Collection Room: thrones, medals and the showcase, the latest
## thrones on display, and the way in.
func _collection() -> Control:
	var profile := App.profiles.profile
	var card := PanelContainer.new()
	var frame := UiTheme.card(Palette.LOW, UiTheme.RADIUS_LG, 12)
	frame.set_content_margin_all(30)
	card.add_theme_stylebox_override("panel", frame)
	var column := Kit.vbox(22)
	card.add_child(column)
	var head := HBoxContainer.new()
	column.add_child(head)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	head.add_child(titles)
	titles.add_child(Royal.caps("Player reliquary", UiTheme.LABEL_SM, Palette.GOLD_DIM))
	var room := Royal.head("Royal Collection Room", UiTheme.HEAD_SM, Palette.ON_SURFACE, 700)
	room.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	room.custom_minimum_size.x = 60
	titles.add_child(room)
	var inspect := Royal.icon_label("visibility", Royal.head("Inspect 3D Hall", UiTheme.LABEL_SM, Palette.PRIMARY, 800), Palette.PRIMARY, 30)
	inspect.move_child(inspect.get_child(1), 0)
	inspect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	inspect.mouse_filter = Control.MOUSE_FILTER_STOP
	inspect.gui_input.connect(_tap.bind(func() -> void: App.router.go(App.COLLECTION)))
	head.add_child(inspect)
	var medals := Medals.earned(profile)
	var slots := Kit.hbox(15)
	column.add_child(slots)
	slots.add_child(_slot("chair", Palette.GOLD_DIM, profile.thrones.size(), Cups.HALLS.size(), "Thrones claimed"))
	slots.add_child(_slot("military_tech", Palette.PRIMARY, medals, Medals.MEDALS.size(), "Medals earned"))
	slots.add_child(_slot("diamond", Palette.TERTIARY_C, profile.owned.size(), Cosmetics.ITEMS.size(), "Showcase items"))
	column.add_child(_relics(profile))
	var visit := PressButton.new("Visit Throne Rooms", "quiet", "travel_explore", 82, UiTheme.LABEL_MD)
	visit.radius = float(UiTheme.RADIUS)
	visit.set_kind("quiet")
	visit.pressed.connect(func() -> void: App.router.go(App.COLLECTION))
	column.add_child(visit)
	return card


func _slot(icon: String, tint: Color, value: int, total: int, label: String) -> Control:
	var panel := PanelContainer.new()
	var style := UiTheme.card(Palette.CONTAINER, UiTheme.RADIUS, 0)
	style.set_content_margin_all(15)
	panel.add_theme_stylebox_override("panel", style)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 7)
	panel.add_child(column)
	var icon_node := Symbol.new(icon, 48, tint, true)
	icon_node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	column.add_child(icon_node)
	var count := HBoxContainer.new()
	count.alignment = BoxContainer.ALIGNMENT_CENTER
	count.add_theme_constant_override("separation", 6)
	column.add_child(count)
	count.add_child(Royal.head(str(value), UiTheme.HEAD_SM, Palette.ON_SURFACE, 700))
	var of := UiTheme.label("/ %d" % total, UiTheme.BODY_SM, Palette.OUTLINE)
	of.size_flags_vertical = Control.SIZE_SHRINK_END
	count.add_child(of)
	var name := Royal.head(label, UiTheme.LABEL_SM, Palette.ON_VARIANT, 800)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name.custom_minimum_size.x = 60
	column.add_child(name)
	return panel


## The three latest thrones on display, or empty plinths.
func _relics(profile: Profile) -> Control:
	var won: Array = []
	for hall: Dictionary in Cups.HALLS:
		if profile.thrones.get(hall.id, 0) > 0:
			won.append(hall)
	var shown: Array = won.slice(maxi(0, won.size() - 3))
	var banner := PanelContainer.new()
	var style := UiTheme.card(Palette.HIGH, UiTheme.RADIUS, 0)
	style.set_content_margin_all(15)
	banner.add_theme_stylebox_override("panel", style)
	banner.custom_minimum_size = Vector2(0, 207)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 22)
	banner.add_child(row)
	var tints := [Palette.GOLD_DIM, Palette.PRIMARY, Palette.TERTIARY_C]
	for i in 3:
		var column := VBoxContainer.new()
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 4)
		row.add_child(column)
		var has := i < shown.size()
		var tint: Color = tints[i] if has else Palette.OUTLINE
		var orb := Royal.tile(HallCards.ICONS.get(shown[i].id, "castle") if has else "lock", tint, 89, Color(tint, 0.25), 48, has, true)
		orb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(orb)
		var name := Royal.head(shown[i].name if has else "To claim", UiTheme.LABEL_SM, tint, 800)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(name)
	return banner


## The Weekly League: division, rank and points, the week's progress.
func _league() -> Control:
	var state := App.tournament.state
	var card := CardButton.new(Palette.LOW, 30, Color.TRANSPARENT, UiTheme.RADIUS_LG, 0.0)
	card.pressed.connect(func() -> void: App.router.go(App.TOURNAMENT))
	var column := Kit.vbox(15, true)
	card.add_child(column)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(head)
	var title := Royal.icon_label("diversity_3", Royal.head("Weekly League", UiTheme.HEAD_SM, Palette.ON_SURFACE, 700), Palette.GOLD_DIM, 41, false, 7)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(Royal.head("%s division" % WeeklyTournament.division_name(state.division), UiTheme.LABEL_SM, Palette.PRIMARY, 800))
	column.add_child(Royal.text("Rank #%d with %d points. Wins score %d, games played %d. The week ends in %d days." % [App.tournament.rank(), state.points, WeeklyTournament.WIN_POINTS, WeeklyTournament.PLAYED_POINTS, App.tournament.days_left()], UiTheme.BODY_MD, Palette.ON_VARIANT, true))
	column.add_child(Kit.bar(App.tournament.progress(), Palette.SECONDARY_C, 11, Palette.HIGHEST))
	var standings := PressButton.new("View Standings", "quiet", "leaderboard", 82, UiTheme.HEAD_SM)
	standings.radius = float(UiTheme.RADIUS)
	standings.set_kind("quiet")
	standings.pressed.connect(func() -> void: App.router.go(App.TOURNAMENT))
	column.add_child(standings)
	return card


func _tap(event: InputEvent, action: Callable) -> void:
	var tap := event as InputEventMouseButton
	if tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
		App.feedback.tap()
		action.call()
