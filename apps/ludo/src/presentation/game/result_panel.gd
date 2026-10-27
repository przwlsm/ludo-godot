class_name ResultPanel
extends ColorRect
## The end of a match, after the design mockups: a gold VICTORY banner (or the
## winner's name), the podium of the top three, the spoils (coins, XP, gems),
## the Royal Pass bar filling up with a tier-up flash, the match highlights, and
## Play again / Lobby. Scrolls on short screens.

signal play_again
signal home

const MEDALS := [Color("#ffc531"), Color("#cbd5e1"), Color("#e7a36b")]


## `names` and `tint_of` turn a colour into a display name and a seat colour;
## `reward` may be null (no reward recorded).
func _init(
	state: GameState, names: Callable, tint_of: Callable, winner_is_you: bool,
	reward: MatchReward, xp_before: int, xp_after: int, again_text := "Play again",
	stats: MatchStats = null, you := "",
) -> void:
	color = Color(Palette.SCRIM, 0.0)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	margin.add_theme_constant_override("margin_top", 40)
	margin.add_theme_constant_override("margin_bottom", 40)
	scroll.add_child(margin)
	var panel := PanelContainer.new()
	var box := UiTheme.card(Palette.SURFACE, 32, 30, Color(Palette.GOLD, 0.4))
	box.set_content_margin_all(24)
	panel.add_theme_stylebox_override("panel", box)
	margin.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	panel.add_child(column)

	column.add_child(_banner(state, names, winner_is_you, you))
	column.add_child(_podium(state, names, tint_of, reward, you))
	if reward != null:
		column.add_child(_spoils(reward))
		column.add_child(_pass_progress(xp_before, xp_after))
	if stats != null:
		column.add_child(_highlights(state, stats, you))

	var again := PressButton.new(again_text.to_upper(), "primary", "play", 100, UiTheme.TITLE)
	again.pressed.connect(func() -> void: play_again.emit())
	column.add_child(again)
	var lobby := PressButton.new("Back to Lobby", "outline", "home", 80, UiTheme.BODY)
	lobby.pressed.connect(func() -> void: home.emit())
	column.add_child(lobby)

	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "color:a", Palette.SCRIM.a, 0.35)
	panel.scale = Vector2(0.86, 0.86)
	panel.modulate.a = 0.0
	panel.resized.connect(func() -> void: panel.pivot_offset = panel.size / 2.0)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.1)
	tween.tween_property(panel, "modulate:a", 1.0, 0.3).set_delay(0.1)


func _banner(state: GameState, names: Callable, winner_is_you: bool, you: String) -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	var top := UiTheme.label("★  MATCH COMPLETE  ★", UiTheme.CAPTION - 2, Palette.GOLD_TEXT, 800)
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(top)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 110)
	column.add_child(stage)
	if winner_is_you:
		var rays := ScreenKit.rays(Palette.GOLD, 0.45)
		rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rays.offset_top = -40
		rays.offset_bottom = 40
		stage.add_child(rays)
	var plate := Control.new()
	plate.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var text := "VICTORY!" if winner_is_you else ("%s WON" % names.call(state.winner)).to_upper()
	plate.draw.connect(func() -> void:
		var w := minf(plate.size.x, 520.0)
		var rect := Rect2(Vector2((plate.size.x - w) / 2.0, 10), Vector2(w, 90))
		Smooth.rounded_rect(plate, rect, 24, Palette.GOLD_DEEP)
		Smooth.rounded_rect(plate, Rect2(rect.position, rect.size - Vector2(0, 7)), 24, Palette.GOLD)
		Smooth.rounded_rect(plate, Rect2(rect.position + Vector2(16, 8), Vector2(rect.size.x - 32, 20)), 10, Color(1, 1, 1, 0.28))
		ScreenKit.centered_text(plate, text, rect.get_center() - Vector2(0, 4), 52 if text.length() < 12 else 38, Palette.ON_GOLD, UiTheme.display_font(900))
	)
	stage.add_child(plate)
	var place := ProfileService.placement_of(state, you) if you != "" else 0
	var ordinal := ["", "1ST PLACE", "2ND PLACE", "3RD PLACE", "4TH PLACE"]
	var sub := UiTheme.label("%s · SEASON %d" % [ordinal[place] if place < ordinal.size() else "#%d" % place, App.profiles.season()] if place > 0 else "GOOD GAME", UiTheme.CAPTION, Palette.SUBTLE, 800)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(sub)
	return column


func _podium(state: GameState, names: Callable, tint_of: Callable, reward: MatchReward, you: String) -> Control:
	var standings := GameVariant.standings(state)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var order := [1, 0, 2] if standings.size() >= 3 else [1, 0]
	for rank in order:
		if rank >= standings.size():
			continue
		var seat: String = standings[rank]
		var first: bool = rank == 0
		var cell := PanelContainer.new()
		var cell_box := UiTheme.card(Color(Palette.GOLD, 0.14) if first else Palette.SURFACE_LOW, 22, 0, Color(Palette.GOLD, 0.55) if first else Palette.LINE)
		cell_box.content_margin_top = 12 if first else 30
		cell_box.content_margin_bottom = 14
		cell_box.content_margin_left = 10
		cell_box.content_margin_right = 10
		cell.add_theme_stylebox_override("panel", cell_box)
		cell.custom_minimum_size = Vector2(196 if first else 170, 0)
		cell.size_flags_vertical = Control.SIZE_SHRINK_END
		var column := VBoxContainer.new()
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_theme_constant_override("separation", 4)
		cell.add_child(column)
		var tint: Color = tint_of.call(seat)
		var size := 108.0 if first else 84.0
		var avatar := Control.new()
		avatar.custom_minimum_size = Vector2(size, size + (30 if first else 0))
		avatar.draw.connect(func() -> void:
			var c := Vector2(avatar.size.x / 2.0, avatar.size.y - size / 2.0)
			var portrait := Art.portrait(seat)
			if portrait == null:
				Smooth.circle(avatar, c, size / 2.0, MEDALS[rank])
				Smooth.circle(avatar, c, size / 2.0 - 5, tint)
				Icon.paint(avatar, "person" if seat == you else "robot", Rect2(c - Vector2(size * 0.27, size * 0.3), Vector2(size * 0.54, size * 0.54)), Palette.ON_COLOR)
			else:
				Art.paint_portrait(avatar, portrait, c, size / 2.0, MEDALS[rank])
			if first:
				Icon.paint(avatar, "crown", Rect2(Vector2(avatar.size.x / 2.0 - 26, -4), Vector2(52, 52)))
			Smooth.circle(avatar, c + Vector2(0, size / 2.0 - 4), 15, MEDALS[rank])
			ScreenKit.centered_text(avatar, str(rank + 1), c + Vector2(0, size / 2.0 - 4), 20, Palette.ON_GOLD)
		)
		column.add_child(avatar)
		var name := UiTheme.label(names.call(seat), UiTheme.LABEL, Palette.TEXT, 800)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.clip_text = true
		column.add_child(name)
		var detail := UiTheme.label("WINNER" if first else ["", "Silver", "Bronze"][rank], UiTheme.CAPTION - 3, Palette.GOLD_TEXT if first else Palette.SUBTLE, 800)
		detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(detail)
		if seat == you and reward != null:
			var chip := ScreenKit.tag("+%s coins" % CurrencyChip.format(reward.coins), Palette.GOLD, Palette.ON_GOLD, 16)
			chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			column.add_child(chip)
		row.add_child(cell)
	return row


func _spoils(reward: MatchReward) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.card(Palette.SURFACE_LOW, 22, 0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)
	var head := HBoxContainer.new()
	var title := UiTheme.label("Victory Spoils" if reward.won() else "Match Spoils", UiTheme.BODY, Palette.TEXT, 800)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	head.add_child(ScreenKit.tag("CLAIMED", Color(Palette.GREEN_FILL, 0.18), Palette.GREEN, 16))
	column.add_child(head)
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 12)
	column.add_child(tiles)
	var items := [["coin", "Coins earned", "+%s" % CurrencyChip.format(reward.coins)], ["bolt", "Season XP", "+%d XP" % reward.xp]]
	if reward.gems > 0:
		items.append(["gem", "Gems", "+%d" % reward.gems])
	for i in items.size():
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", UiTheme.card(Palette.SURFACE, 18, 0))
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		tile.add_child(line)
		line.add_child(ScreenKit.icon_tile(items[i][0], Palette.GOLD if i == 0 else (Palette.BLUE if i == 1 else Palette.GEM), 52))
		var texts := VBoxContainer.new()
		texts.add_theme_constant_override("separation", 0)
		line.add_child(texts)
		texts.add_child(UiTheme.label(items[i][1], UiTheme.CAPTION - 4, Palette.SUBTLE, 700))
		texts.add_child(UiTheme.label(items[i][2], UiTheme.BODY, Palette.TEXT, 800))
		tiles.add_child(tile)
		tile.modulate.a = 0.0
		var tween := tile.create_tween()
		tween.tween_interval(0.6 + i * 0.18)
		tween.tween_property(tile, "modulate:a", 1.0, 0.2)
		tween.tween_callback(func() -> void:
			App.feedback.play("tap", -4.0, 1.3 + i * 0.15)
			Motion.pop(tile, 1.08)
		)
	return card


func _pass_progress(xp_before: int, xp_after: int) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.card(Palette.SURFACE_LOW, 22, 0))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)
	var tier_before := RoyalPass.tier_reached(xp_before)
	var tier_after := RoyalPass.tier_reached(xp_after)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var label := UiTheme.label("Tier %d → Tier %d" % [tier_before, tier_before + 1], UiTheme.LABEL, Palette.TEXT, 800)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(label)
	var flash := ScreenKit.tag("TIER UP!", Palette.GOLD, Palette.ON_GOLD)
	flash.visible = false
	head.add_child(flash)
	var count := UiTheme.label("%d / %d XP" % [RoyalPass.xp_into_tier(xp_after), RoyalPass.TIER_XP], UiTheme.CAPTION - 2, Palette.GOLD_TEXT, 800)
	head.add_child(count)
	box.add_child(head)
	var bar := SmoothBar.new(float(RoyalPass.xp_into_tier(xp_before)) / RoyalPass.TIER_XP, Palette.GOLD, 20)
	box.add_child(bar)
	var tween := bar.create_tween()
	tween.tween_interval(1.1)
	if tier_after > tier_before:
		tween.tween_property(bar, "value", 1.0, 0.6).set_trans(Tween.TRANS_CUBIC)
		tween.tween_callback(func() -> void:
			label.text = "Tier %d → Tier %d" % [tier_after, mini(RoyalPass.TIERS, tier_after + 1)]
			flash.visible = true
			Motion.pop(flash, 1.3)
			App.feedback.reward()
			bar.value = 0.0
		)
	tween.tween_property(bar, "value", float(RoyalPass.xp_into_tier(xp_after)) / RoyalPass.TIER_XP, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return card


func _highlights(state: GameState, stats: MatchStats, you: String) -> Control:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UiTheme.card(Palette.SURFACE_LOW, 22, 0))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	card.add_child(column)
	column.add_child(UiTheme.label("Match Highlights", UiTheme.BODY, Palette.TEXT, 800))
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 12)
	column.add_child(tiles)
	var home := 0
	if you != "" and state.player_of(you) != null:
		home = state.player_of(you).coins_home(state.player_count())
	var items := [["dice", str(stats.sixes), "Sixes rolled"], ["close", str(stats.captures), "Knocked out"], ["check", "%d%%" % roundi(100.0 * home / maxi(1, state.goal)), "Coins home"]]
	for item in items:
		var tile := PanelContainer.new()
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.add_theme_stylebox_override("panel", UiTheme.card(Palette.SURFACE, 18, 0))
		var inner := VBoxContainer.new()
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", 2)
		tile.add_child(inner)
		var icon := Icon.new(item[0], 40, Palette.GOLD)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		inner.add_child(icon)
		var value := UiTheme.label(item[1], UiTheme.TITLE, Palette.TEXT, 800)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inner.add_child(value)
		var name := UiTheme.label(item[2], UiTheme.CAPTION - 4, Palette.SUBTLE, 700)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		inner.add_child(name)
		tiles.add_child(tile)
	return card
