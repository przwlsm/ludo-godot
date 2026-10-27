class_name ProfileScreen
extends Control
## Player Card: the player's avatar in a turning gold ring with their level,
## rank emblem and name, their id (tap to copy) and season XP; the rank ladder
## to Grandmaster; games, wins and win rate counting up; the trophy shelf of
## thrones won; the current win streak; what they have equipped; their
## medals; and the way to the collection, the store and settings.

const RANKS := [[0, "Rookie"], [5, "Squire"], [10, "Knight"], [15, "Baron"], [20, "Duke"], [25, "Royal"], [30, "Grandmaster"]]
const NUMERALS := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"]

var _time := 0.0
## Controls redrawn every frame for their motion (the avatar ring, the XP shine).
var _animated: Array[Control] = []


func _ready() -> void:
	var profile := App.profiles.profile
	add_child(EmeraldBackdrop.new(Vector2(0.5, 0.18), false))
	var outer := VBoxContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("separation", 0)
	add_child(outer)
	var body := Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer.add_child(body)
	outer.add_child(NavBar.new(App.PROFILE))
	var column := Kit.page(body, 14, 8)
	column.add_child(Kit.header("Player Card", "avatar", _edit, func() -> void: App.router.go(App.SETTINGS), true))
	var content := ScreenKit.scroller(column, 18)
	var parts: Array = [
		_card(profile),
		_ranks(profile),
		_stats(profile),
		Kit.section("Trophy showcase", "Thrones", "Collection  ›", func() -> void: App.router.go(App.COLLECTION), true),
		_trophies(profile),
		_streak(profile),
		Kit.section("Equipped", "Your loadout", "Store  ›", func() -> void: App.router.go(App.STORE), true),
		_loadout(profile),
		Kit.section("Milestones", "Medals", "", Callable(), true),
		_medals(profile),
	]
	var edit := CtaButton.new("Edit profile", "ghost", false, 88)
	edit.pressed.connect(_edit)
	parts.append(edit)
	for part in parts:
		content.add_child(part)
	Kit.reveal(parts)


func go_back() -> void:
	App.router.go(App.HOME)


func _process(delta: float) -> void:
	_time += delta
	if App.preferences.get_flag("reduced_motion"):
		return
	for control in _animated:
		control.queue_redraw()


static func level_of(profile: Profile) -> int:
	return maxi(1, RoyalPass.tier_reached(profile.pass_xp))


static func rank_of(level: int) -> String:
	return RANKS[rank_index(level)][1]


static func rank_index(level: int) -> int:
	var index := 0
	for i in RANKS.size():
		if level >= RANKS[i][0]:
			index = i
	return index


## A stable eight-digit id for this phone's player, shown as "3819 2047".
static func player_id() -> String:
	var digits := "%08d" % (absi(hash(OS.get_unique_id() + "royal-road")) % 100000000)
	return digits.left(4) + " " + digits.right(4)


# ---------- the card ----------

func _card(profile: Profile) -> Control:
	var panel := PanelContainer.new()
	var box := UiTheme.card(Palette.EMERALD_CARD, 36, 16, Color(Palette.GOLD, 0.3))
	box.set_border_width_all(2)
	box.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var top := HBoxContainer.new()
	var region := OS.get_locale().right(2) if OS.get_locale().length() >= 5 else ""
	var flag: Control = ScreenKit.tag(region, Color(1, 1, 1, 0.1), Palette.EMERALD_TEXT, 14) if region != "" else Control.new()
	flag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(flag)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	var share := Kit.header_button("share", true)
	share.pressed.connect(_copy_id)
	top.add_child(share)
	column.add_child(top)

	var level := level_of(profile)
	var avatar := Control.new()
	avatar.custom_minimum_size = Vector2(0, 210)
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var text := Kit.initials(profile.name)
	avatar.draw.connect(func() -> void:
		var c := Vector2(avatar.size.x / 2.0, 100)
		Textures.draw_at(avatar, Textures.soft(), c, 150.0, Color(1, 0.85, 0.4, 0.16))
		# A gold ring with a bright arc chasing round it.
		Smooth.ring(avatar, c, 96, 4, Color(Palette.GOLD, 0.25))
		var a := _time * 1.4
		avatar.draw_arc(c, 96, a, a + 1.6, 40, Palette.GOLD_LIGHT, 5, true)
		avatar.draw_arc(c, 96, a + PI, a + PI + 0.7, 24, Color(Palette.GOLD, 0.6), 4, true)
		var rect := Rect2(c - Vector2(74, 74), Vector2(148, 148))
		Smooth.rounded_rect(avatar, rect, 44, Palette.GOLD)
		Smooth.rounded_rect(avatar, rect.grow(-7), 38, Palette.avatar_color(profile.name))
		Smooth.rounded_rect(avatar, Rect2(rect.position + Vector2(10, 10), Vector2(rect.size.x - 20, 50)), 26, Color(1, 1, 1, 0.1))
		ScreenKit.centered_text(avatar, text, c, 50, Color.WHITE, UiTheme.font(800))
		var badge := Rect2(rect.end - Vector2(48, 36), Vector2(58, 42))
		Smooth.rounded_rect(avatar, badge.grow(4), 16, Palette.EMERALD_CARD)
		Smooth.rounded_rect(avatar, badge, 13, Palette.GOLD)
		ScreenKit.centered_text(avatar, str(level), badge.get_center(), 21, Palette.ON_GOLD, UiTheme.font(800))
	)
	_animated.append(avatar)
	column.add_child(avatar)

	var rank_row := HBoxContainer.new()
	rank_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rank_row.add_theme_constant_override("separation", 8)
	var emblem := Icon.new("medal", 26, Palette.GOLD)
	emblem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rank_row.add_child(emblem)
	rank_row.add_child(Kit.caps(rank_of(level), Palette.GOLD, 16))
	column.add_child(rank_row)
	var name := Kit.title(profile.name, 48, Palette.EMERALD_TEXT)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(name)
	var id_row := HBoxContainer.new()
	id_row.alignment = BoxContainer.ALIGNMENT_CENTER
	id_row.add_theme_constant_override("separation", 8)
	id_row.mouse_filter = Control.MOUSE_FILTER_STOP
	id_row.add_child(Kit.body("Player ID · %s" % player_id(), 18, Palette.EMERALD_MUTED))
	var copy := Icon.new("share", 20, Palette.EMERALD_MUTED)
	copy.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	id_row.add_child(copy)
	id_row.gui_input.connect(func(event: InputEvent) -> void:
		var tap := event as InputEventMouseButton
		if tap != null and not tap.pressed:
			_copy_id()
	)
	column.add_child(id_row)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 6
	column.add_child(spacer)
	column.add_child(_xp_bar(profile))
	return panel


func _xp_bar(profile: Profile) -> Control:
	var into := RoyalPass.xp_into_tier(profile.pass_xp)
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(0, 40)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := {"v": 0.0}
	bar.draw.connect(func() -> void:
		var rect := Rect2(Vector2(0, 2), Vector2(bar.size.x, 36))
		Smooth.rounded_rect(bar, rect, 12, Color(0, 0, 0, 0.28))
		if fill.v > 0.0:
			var filled := Rect2(rect.position, Vector2(maxf(24.0, rect.size.x * fill.v), rect.size.y))
			Smooth.rounded_rect(bar, filled, 12, Palette.GOLD)
			Smooth.rounded_rect(bar, Rect2(filled.position + Vector2(6, 4), Vector2(filled.size.x - 12, 10)), 5, Color(1, 1, 1, 0.3))
			# A shine sweeping along the filled part.
			var x := fmod(_time * 160.0, filled.size.x + 120.0) - 60.0
			if x > 0.0 and x < filled.size.x:
				Textures.draw_at(bar, Textures.soft(), Vector2(filled.position.x + x, rect.get_center().y), Vector2(30, 18), Color(1, 1, 1, 0.35))
		ScreenKit.centered_text(bar, "%s / %s XP" % [CurrencyChip.format(into), CurrencyChip.format(RoyalPass.TIER_XP)], rect.get_center(), 17, Palette.ON_GOLD if fill.v > 0.55 else Color.WHITE, UiTheme.font(700))
	)
	_animated.append(bar)
	bar.create_tween().tween_method(func(v: float) -> void: fill.v = v, 0.0, float(into) / RoyalPass.TIER_XP, 1.0).set_delay(0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return bar


# ---------- the rank ladder ----------

## Every rank on a line, the ones reached lit, a glow on yours, and the next one.
func _ranks(profile: Profile) -> Control:
	var current := rank_index(level_of(profile))
	var panel := Kit.panel(true, 28, 20)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	panel.add_child(column)
	var head := HBoxContainer.new()
	var title := Kit.caps("Rank ladder", Palette.EMERALD_MUTED, 13)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var next_text := "Top rank reached" if current == RANKS.size() - 1 else "Next: %s at level %d" % [RANKS[current + 1][1], RANKS[current + 1][0]]
	head.add_child(Kit.caps(next_text, Palette.GOLD, 13))
	column.add_child(head)
	var ladder := Control.new()
	ladder.custom_minimum_size = Vector2(0, 74)
	ladder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ladder.draw.connect(func() -> void:
		var count := RANKS.size()
		var step := (ladder.size.x - 44.0) / (count - 1)
		for i in count - 1:
			ladder.draw_line(Vector2(22 + i * step, 22), Vector2(22 + (i + 1) * step, 22), Palette.GOLD if i < current else Color(1, 1, 1, 0.14), 4.0, true)
		for i in count:
			var c := Vector2(22 + i * step, 22)
			var reached: bool = i <= current
			if i == current:
				Smooth.circle(ladder, c, 20, Color(Palette.GOLD, 0.28))
			Smooth.circle(ladder, c, 15 if i == current else 13, Palette.GOLD if reached else Color(0.06, 0.13, 0.09))
			if reached:
				Icon.paint(ladder, "star", Rect2(c - Vector2(8, 8), Vector2(16, 16)), Palette.ON_GOLD)
			else:
				Smooth.ring(ladder, c, 12, 2.0, Color(1, 1, 1, 0.22))
			var label: String = "YOU" if i == current else "LV %d" % maxi(1, RANKS[i][0])
			ScreenKit.centered_text(ladder, label, c + Vector2(0, 38), 12, Palette.GOLD if i == current else Color(1, 1, 1, 0.5 if reached else 0.3), UiTheme.caps_font())
	)
	column.add_child(ladder)
	return panel


# ---------- stats ----------

func _stats(profile: Profile) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var rate := (100.0 * profile.wins / profile.games) if profile.games > 0 else 0.0
	var specs := [["dice", float(profile.games), "Played", "%d", Palette.LUDO_BLUE], ["crown", float(profile.wins), "Wins", "%d", Palette.GOLD_DEEP], ["chart", rate, "Win rate", "%.0f%%", Palette.GREEN_FILL]]
	for spec in specs:
		var tile := Kit.panel(true, 26, 16)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 6)
		tile.add_child(column)
		var icon := Kit.tile(spec[0], spec[4], 52)
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		column.add_child(icon)
		var value := Kit.title("0", 36, Palette.EMERALD_TEXT)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(value)
		var caption := Kit.caps(spec[2], Palette.EMERALD_MUTED, 12)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(caption)
		var format: String = spec[3]
		var target: float = spec[1]
		if profile.games == 0 and spec[2] == "Win rate":
			value.text = "—"
		else:
			value.create_tween().tween_method(func(v: float) -> void: value.text = format % v, 0.0, target, 1.0).set_delay(0.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		row.add_child(tile)
	return row


# ---------- trophies, streak, loadout, medals ----------

## The three best thrones won, as gold arches on a shelf (empty arches wait).
func _trophies(profile: Profile) -> Control:
	var won: Array = []
	for i in range(Cups.HALLS.size() - 1, -1, -1):
		if profile.thrones.has(Cups.HALLS[i].id):
			won.append(i)
	var panel := Kit.panel(true, 28, 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	panel.add_child(row)
	for slot in 3:
		var has: bool = slot < won.size()
		var index: int = won[slot] if has else 0
		var cell := VBoxContainer.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_theme_constant_override("separation", 6)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.add_child(Arch.control("won" if has else "locked", 78, NUMERALS[index] if has else "R"))
		var shelf := Control.new()
		shelf.custom_minimum_size = Vector2(0, 10)
		shelf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shelf.draw.connect(func() -> void:
			Smooth.rounded_rect(shelf, Rect2(Vector2(shelf.size.x * 0.15, 2), Vector2(shelf.size.x * 0.7, 6)), 3, Color(Palette.GOLD, 0.45) if has else Color(1, 1, 1, 0.1))
		)
		cell.add_child(shelf)
		var label := Kit.body(Kit.hall_short(Cups.HALLS[index]) if has else "To win", 16, Palette.EMERALD_TEXT if has else Palette.EMERALD_MUTED)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(label)
		cell.gui_input.connect(func(event: InputEvent) -> void:
			var tap := event as InputEventMouseButton
			if tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
				App.feedback.tap()
				if has:
					App.router.go(App.THRONE, {"hall": Cups.HALLS[index].id})
				else:
					App.router.go(App.CUPS)
		)
		row.add_child(cell)
	return panel


func _streak(profile: Profile) -> Control:
	var card := Kit.card(true, 18)
	card.pressed.connect(func() -> void: App.router.go(App.MATCH, {"mode": "computer"}))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 18)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(line)
	line.add_child(Kit.tile(str(profile.win_streak), Palette.GOLD, 90, Palette.ON_GOLD))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 6)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(texts)
	texts.add_child(Kit.caps("Current streak", Palette.EMERALD_MUTED, 13))
	var mood := "Hot hand" if profile.win_streak >= 3 else ("On a roll" if profile.win_streak > 0 else "Start a streak")
	texts.add_child(UiTheme.label(mood, UiTheme.BODY - 1, Palette.EMERALD_TEXT, 700))
	# Progress towards beating the personal best.
	var target := maxi(3, profile.best_streak + 1)
	texts.add_child(Kit.bar(float(profile.win_streak) / target, Palette.GOLD, 8, Color(1, 1, 1, 0.12)))
	texts.add_child(Kit.body("Personal best: %d win%s in a row" % [profile.best_streak, "" if profile.best_streak == 1 else "s"], 17, Palette.EMERALD_MUTED))
	return card


## What is equipped: board, dice, pawn and table, each tappable.
func _loadout(profile: Profile) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var table_path := "res://assets/store/%s.jpg" % profile.table
	var items := [
		[profile.board, Art.texture("iso_board_" + profile.board), "Board", [App.STORE, {"tab": 0}]],
		[profile.dice, Art.texture("iso_dice_" + profile.dice), "Dice", [App.VAULT, {"id": profile.dice}]],
		[profile.pawn, Art.texture("pawn_crown_" + profile.pawn), "Pawn", [App.ATELIER, {"id": profile.pawn}]],
		[profile.table, load(table_path) if ResourceLoader.exists(table_path) else null, "Table", [App.STORE, {"tab": 3}]],
	]
	for item in items:
		var card := Kit.card(true, 10)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 4)
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(column)
		var art := Control.new()
		art.custom_minimum_size = Vector2(0, 96)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var picture: Texture2D = item[1]
		var table: bool = item[2] == "Table"
		art.draw.connect(func() -> void:
			Smooth.rounded_rect(art, Rect2(Vector2.ZERO, art.size), 16, Color(0, 0, 0, 0.2))
			if picture != null and not table:
				var side := minf(art.size.x, art.size.y) * 0.95
				art.draw_texture_rect(picture, Rect2((art.size - Vector2(side, side)) / 2.0, Vector2(side, side)), false)
		)
		if table and picture != null:
			var image := ScreenKit.rounded_image(picture, 16, 1.2)
			image.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			art.add_child(image)
		column.add_child(art)
		var caption := Kit.caps(item[2], Palette.GOLD, 11)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		column.add_child(caption)
		var name := Kit.body(Cosmetics.name_of(item[0]), 15, Palette.EMERALD_TEXT)
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name.clip_text = true
		column.add_child(name)
		var route: Array = item[3]
		card.pressed.connect(func() -> void: App.router.go(route[0], route[1]))
		row.add_child(card)
	return row


## The medals as badges, earned ones lit and glowing, the rest with a ring
## showing how close they are; tap one for what it takes.
func _medals(profile: Profile) -> Control:
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for medal: Array in CollectionScreen.MEDALS:
		var value: int = profile.thrones.size() if medal[3] == "thrones" else profile.get(medal[3])
		var earned: bool = value >= medal[4]
		var cell := Control.new()
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.custom_minimum_size = Vector2(0, 128)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.draw.connect(func() -> void:
			var c := Vector2(cell.size.x / 2.0, 46)
			if earned:
				Textures.draw_at(cell, Textures.soft(), c, 52.0, Color(1, 0.85, 0.4, 0.22))
			Smooth.circle(cell, c, 38, Color(Palette.GOLD, 0.2) if earned else Color(1, 1, 1, 0.05))
			Smooth.ring(cell, c, 38, 2.5, Palette.GOLD if earned else Color(1, 1, 1, 0.14))
			Icon.paint(cell, "medal", Rect2(c - Vector2(24, 26), Vector2(48, 48)), Palette.GOLD if earned else Color(1, 1, 1, 0.22))
			if not earned:
				var progress := clampf(float(value) / medal[4], 0.0, 1.0)
				if progress > 0.0:
					cell.draw_arc(c, 38, -PI / 2.0, -PI / 2.0 + TAU * progress, 40, Color(Palette.GOLD, 0.7), 3.0, true)
			ScreenKit.centered_text(cell, medal[1], Vector2(c.x, 106), 15, Palette.EMERALD_TEXT if earned else Palette.EMERALD_MUTED, UiTheme.font(700))
		)
		cell.gui_input.connect(func(event: InputEvent) -> void:
			var tap := event as InputEventMouseButton
			if tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
				App.feedback.tap()
				ScreenKit.toast(self, "%s: %s (%d / %d)" % [medal[1], medal[2], mini(value, medal[4]), medal[4]], "check" if earned else "lock")
		)
		grid.add_child(cell)
	return grid


func _copy_id() -> void:
	DisplayServer.clipboard_set("Royal Road player %s · %s" % [App.profiles.profile.name, player_id()])
	App.feedback.tap()
	ScreenKit.toast(self, "Player ID copied", "check")


func _edit() -> void:
	Sheet.name_entry(self, "Edit your name", "Save", func(name: String) -> void:
		App.profiles.rename(name)
		App.router.reload()
	)
