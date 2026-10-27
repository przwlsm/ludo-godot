extends Control
## The weekly tournament: the player's league and week (points, rank, how far
## to promotion), last week's prize to claim, the prize tiers, and the live
## leaderboard. Every match against the computer scores: 3 for a win, 1 otherwise.

## The top three's pills: muted gold, silver and bronze.
const PILLS := [Color("#a3906a"), Color("#77777b"), Color("#8c7262")]
## Portraits for the other players, picked by name so each keeps theirs.
const PORTRAITS := ["red", "green", "yellow", "purple", "orange", "pink", "cyan", "blue"]
const PRIZE_TIERS := [[1, "1st"], [2, "2nd - 3rd"], [4, "4th - 10th"], [11, "11th - 50th"], [51, "Everyone who plays"]]

var _coins: CurrencyChip
var _gems: CurrencyChip


func _ready() -> void:
	var profile := App.profiles.profile
	var column := ScreenKit.page(self)
	_coins = CurrencyChip.new("coin", profile.coins)
	_gems = CurrencyChip.new("gem", profile.gems)
	column.add_child(Kit.header("Weekly League", "back", go_back))
	var content := ScreenKit.scroller(column, 16)
	var parts := [_hero()]
	var last := App.tournament.state.last
	if not last.is_empty() and not last.claimed:
		parts.append(_last_week(last))
	parts.append(ScreenKit.section("Prizes"))
	parts.append(_prizes())
	parts.append(ScreenKit.section("Leaderboard"))
	parts.append(_leaderboard())
	for part in parts:
		content.add_child(part)
	Motion.rise_in(parts, 0.05)
	App.profiles.changed.connect(func(p: Profile) -> void:
		_coins.set_value(p.coins)
		_gems.set_value(p.gems)
	)

	var play := PressButton.new("Play to score", "primary", "play", 96, UiTheme.TITLE)
	play.pressed.connect(func() -> void: App.router.go(App.MATCH, {"mode": "computer"}))
	column.add_child(play)


func go_back() -> void:
	App.router.go(App.CUPS)


func _hero() -> Control:
	var state := App.tournament.state
	var division := state.division
	var tint := Color(WeeklyTournament.DIVISION_COLORS[division - 1])
	var card := CardButton.new(Palette.NAVY_HERO_TOP, 26, Palette.NAVY_HERO_BOTTOM)
	card.enabled = false
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(column)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(top)
	top.add_child(_shield(tint, division, 120))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(texts)
	texts.add_child(ScreenKit.tag("%d DAYS LEFT" % App.tournament.days_left(), Color(1, 1, 1, 0.14), Palette.ON_NAVY))
	texts.add_child(UiTheme.label("%s League" % WeeklyTournament.division_name(division), UiTheme.TITLE, tint.lightened(0.25), 800))
	texts.add_child(UiTheme.label("Rank #%d · %d points" % [App.tournament.rank(), state.points], UiTheme.BODY, Palette.ON_NAVY, 700))
	texts.add_child(UiTheme.label("%d wins · %d games this week" % [state.wins, state.games], UiTheme.CAPTION, Palette.ON_NAVY_MUTED))

	var promote: int = WeeklyTournament.PROMOTE_AT[division - 1]
	var demote: int = WeeklyTournament.DEMOTE_BELOW[division - 1]
	if promote > 0:
		var bar := SmoothBar.new(0.0, Palette.GOLD, 20, Color(1, 1, 1, 0.16))
		column.add_child(bar)
		bar.animate_to(float(state.points) / promote, 0.9, 0.3)
		var next_name := WeeklyTournament.division_name(division + 1)
		var to_go := maxi(0, promote - state.points)
		column.add_child(UiTheme.label("Promoted to %s!" % next_name if to_go == 0 else "%d points to promote to %s" % [to_go, next_name], UiTheme.LABEL, Palette.GOLD_LIGHT, 700))
	else:
		column.add_child(UiTheme.label("Top league: the Legend week pays the best prizes.", UiTheme.LABEL, Palette.GOLD_LIGHT, 700))
	if demote > 0:
		column.add_child(UiTheme.label("Under %d points by Monday drops you a league." % demote, UiTheme.CAPTION, Palette.ON_NAVY_MUTED))
	return card


func _last_week(last: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.card(Palette.SURFACE, UiTheme.RADIUS, 8, Palette.GOLD))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	card.add_child(row)
	row.add_child(ScreenKit.icon_tile("trophy", Palette.GOLD, 80))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 2)
	row.add_child(texts)
	texts.add_child(UiTheme.label("Last week: #%d with %d points" % [last.rank, last.points], UiTheme.BODY, Palette.TEXT, 800))
	var move := ""
	if last.to > last.from:
		move = " · Promoted to %s" % WeeklyTournament.division_name(last.to)
	elif last.to < last.from:
		move = " · Dropped to %s" % WeeklyTournament.division_name(last.to)
	texts.add_child(UiTheme.label("%s coins%s%s" % [CurrencyChip.format(last.coins), " + %d gems" % last.gems if last.gems > 0 else "", move], UiTheme.CAPTION, Palette.SUBTLE))
	var claim := PressButton.new("Claim", "success", "", 76, UiTheme.LABEL)
	claim.custom_minimum_size.x = 140
	claim.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	claim.pressed.connect(func() -> void:
		var paid := App.tournament.claim()
		if paid.is_empty():
			return
		App.feedback.reward()
		Sparkle.burst(self, claim.get_global_rect().get_center() - global_position, Palette.GOLD, 36, 60)
		ScreenKit.toast(self, "Prize claimed", "trophy")
		card.queue_free()
	)
	row.add_child(claim)
	return card


func _prizes() -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.card())
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	card.add_child(column)
	for tier in PRIZE_TIERS:
		var prize := WeeklyTournament.prize(tier[0])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var label := UiTheme.label(tier[1], UiTheme.LABEL, Palette.TEXT, 700)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		row.add_child(Icon.new("coin", 28))
		row.add_child(UiTheme.label(CurrencyChip.format(prize.coins), UiTheme.LABEL, Palette.TEXT, 800))
		if prize.gems > 0:
			row.add_child(Icon.new("gem", 26))
			row.add_child(UiTheme.label(str(prize.gems), UiTheme.LABEL, Palette.TEXT, 800))
		column.add_child(row)
	return card


## The standings as a podium list: the top three on large pills in muted gold,
## silver and bronze, everyone else on slim rows, each with a portrait.
func _leaderboard() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	var board := App.tournament.standings()
	for i in board.size():
		column.add_child(_podium_row(board[i], i + 1) if i < 3 else _rank_row(board[i], i + 1))
	return column


func _podium_row(entry: Dictionary, rank: int) -> Control:
	var row := PanelContainer.new()
	var box := UiTheme.card(PILLS[rank - 1], UiTheme.PILL, 10, Color.TRANSPARENT, 0)
	box.content_margin_left = 12
	box.content_margin_right = 28
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	row.add_theme_stylebox_override("panel", box)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	row.add_child(line)
	line.add_child(_portrait(entry, 92.0 if rank == 1 else 78.0))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", -4)
	var points := HBoxContainer.new()
	points.add_theme_constant_override("separation", 8)
	points.add_child(UiTheme.label(str(entry.points), 58 if rank == 1 else 48, Color.WHITE, 300))
	var unit := UiTheme.label("pt" if entry.points == 1 else "pts", UiTheme.CAPTION, Color(1, 1, 1, 0.75), 600)
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	points.add_child(unit)
	texts.add_child(points)
	texts.add_child(UiTheme.label("#%d  ·  %s" % [rank, entry.name], UiTheme.LABEL, Color(1, 1, 1, 0.85), 700))
	line.add_child(texts)
	return row


func _rank_row(entry: Dictionary, rank: int) -> Control:
	var row := PanelContainer.new()
	var box := UiTheme.card(Color(Palette.GOLD, 0.18) if entry.you else Palette.SURFACE, 24, 0, Color.TRANSPARENT, 0)
	box.content_margin_left = 10
	box.content_margin_right = 20
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	row.add_theme_stylebox_override("panel", box)
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	row.add_child(line)
	var tile := Control.new()
	tile.custom_minimum_size = Vector2(52, 52)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.draw.connect(func() -> void:
		Smooth.rounded_rect(tile, Rect2(Vector2.ZERO, tile.size), 16, Palette.SURFACE_HIGH)
		ScreenKit.centered_text(tile, "%02d" % rank, tile.size / 2.0, 22, Palette.TEXT)
	)
	line.add_child(tile)
	line.add_child(_portrait(entry, 52.0))
	var name := UiTheme.label(entry.name, UiTheme.LABEL, Palette.TEXT, 800 if entry.you else 600)
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(name)
	line.add_child(UiTheme.label("%d %s" % [entry.points, "pt" if entry.points == 1 else "pts"], UiTheme.LABEL, Palette.SUBTLE, 700))
	return row


## A player's round 3D portrait: yours, or one picked by their name.
func _portrait(entry: Dictionary, side: float) -> Control:
	var art := Control.new()
	art.custom_minimum_size = Vector2(side, side)
	art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var portrait := Art.portrait("BLUE", true) if entry.you else Art.texture("avatar_" + PORTRAITS[posmod(hash(entry.name), PORTRAITS.size())])
	art.draw.connect(func() -> void: Art.paint_portrait(art, portrait, art.size / 2.0, side / 2.0, Color(1, 1, 1, 0.85)))
	return art


## A league shield in the division's colour with its number of stars.
func _shield(tint: Color, division: int, side: float) -> Control:
	var shield := Control.new()
	shield.custom_minimum_size = Vector2(side, side)
	shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield.draw.connect(func() -> void:
		var s := shield.size.x
		var p := func(x: float, y: float) -> Vector2: return Vector2(x, y) * s
		var outline := PackedVector2Array([p.call(0.5, 0.04), p.call(0.88, 0.16), p.call(0.84, 0.56), p.call(0.5, 0.96), p.call(0.16, 0.56), p.call(0.12, 0.16)])
		Smooth.polygon(shield, outline, tint.darkened(0.35))
		var inner := PackedVector2Array()
		for point in outline:
			inner.append(Vector2(s, s) * 0.5 + (point - Vector2(s, s) * 0.5) * 0.84)
		Smooth.polygon(shield, inner, tint)
		Textures.draw_at(shield, Textures.soft(), p.call(0.38, 0.3), s * 0.2, Color(1, 1, 1, 0.35))
		for i in division:
			var x := 0.5 + (i - (division - 1) / 2.0) * 0.15
			Smooth.polygon(shield, Smooth.star(p.call(x, 0.5), s * 0.075, 0.45), Color.WHITE)
	)
	return shield
