extends Control
## Cups: the Royal Road. The hero shows the hall you are up to (or the one you
## tap) with its throne turning in 3D, the prize, your path through the
## knockout (semifinal, final, throne) and the way in. Below, the eight halls
## stand on a road: a node for each, gold and crowned once won, a glow on the
## hall you are up to, the rest still to climb. Then the Weekly League and
## the arena map.

const NUMERALS := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"]

var _selected := ""
var _hero_slot: VBoxContainer
var _cards := {}


func _ready() -> void:
	var column := ScreenKit.tab_page(self, App.CUPS)
	column.add_child(Kit.header("Royal Road", "avatar", func() -> void: App.router.go(App.PROFILE), func() -> void: App.router.go(App.ROAD)))
	var content := ScreenKit.scroller(column, 16)
	_hero_slot = VBoxContainer.new()
	content.add_child(_hero_slot)
	var won := App.profiles.profile.thrones.size()
	var heading := Kit.section("8 legendary halls", "Choose a cup", "%d / 8 won" % won)
	content.add_child(heading)
	var road := _road()
	content.add_child(road)
	var league := _league_card()
	content.add_child(league)
	var map := Kit.row("flag", Palette.BRAND, "Royal Road map", "See every hall on the island")
	map.pressed.connect(func() -> void: App.router.go(App.ROAD))
	content.add_child(map)
	_select(_up_to())
	Kit.reveal([_hero_slot, heading, road, league, map])


func go_back() -> void:
	App.router.go(App.HOME)


func _busy() -> bool:
	return App.cups.active() and App.cups.bracket.stage() != CupBracket.DONE


func _state(hall: Dictionary) -> String:
	var profile := App.profiles.profile
	if profile.thrones.get(hall.id, 0) > 0:
		return "won"
	return "open" if profile.coins >= hall.entry else "locked"


## The hall the player is up to: the cup in progress, else the first hall not
## yet won that they can afford, else the first hall not yet won.
func _up_to() -> String:
	if _busy():
		return App.cups.bracket.hall_id
	for hall: Dictionary in Cups.HALLS:
		if _state(hall) == "open":
			return hall.id
	for hall: Dictionary in Cups.HALLS:
		if _state(hall) != "won":
			return hall.id
	return Cups.HALLS[Cups.HALLS.size() - 1].id


func _select(hall_id: String) -> void:
	if hall_id == _selected:
		return
	_selected = hall_id
	for child in _hero_slot.get_children():
		child.queue_free()
	var hero := _hero(Cups.hall(hall_id))
	_hero_slot.add_child(hero)
	if not App.preferences.get_flag("reduced_motion"):
		hero.modulate.a = 0.0
		hero.create_tween().tween_property(hero, "modulate:a", 1.0, 0.25)
	for id: String in _cards:
		_cards[id].highlight(Palette.GOLD if id == hall_id else Palette.BORDER, 3.0 if id == hall_id else 1.5)


# ---------- the hero ----------

func _hero(hall: Dictionary) -> Control:
	var index := Cups.HALLS.find(hall)
	var state := _state(hall)
	var busy: bool = _busy() and App.cups.bracket.hall_id == hall.id
	var card := PanelContainer.new()
	var box := UiTheme.card(Palette.NAVY_HERO_BOTTOM, 34, 14, Color(Palette.GOLD, 0.35))
	box.set_border_width_all(2)
	box.set_content_margin_all(0)
	card.add_theme_stylebox_override("panel", box)
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 560)
	stage.clip_contents = true
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(stage)
	var glow := Control.new()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.draw.connect(func() -> void:
		var c := Vector2(glow.size.x * 0.73, glow.size.y * 0.42)
		Textures.draw_at(glow, Textures.soft(), c, glow.size.x * 0.5, Color(0.55, 0.85, 0.6, 0.2))
		var beam := PackedVector2Array([c + Vector2(-40, -c.y), c + Vector2(40, -c.y), c + Vector2(170, 200), c + Vector2(-170, 200)])
		Smooth.polygon(glow, beam, Color(1, 0.95, 0.7, 0.05))
		for i in 3:
			Smooth.ring(glow, c, 120.0 + i * 64.0, 1.5, Color(1, 1, 1, 0.05))
	)
	stage.add_child(glow)
	# The hall's throne, turning on its dais (drag to spin it).
	var throne := Showcase3D.new(Showpieces.throne(true), 12.0, 1.9)
	throne.modulate = Color.WHITE if state != "locked" or busy else Color(0.55, 0.6, 0.58)
	stage.add_child(throne)

	var texts := VBoxContainer.new()
	texts.position = Vector2(30, 30)
	texts.add_theme_constant_override("separation", 8)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(texts)
	var label := "Your next challenge" if hall.id == _up_to() else "Hall %s" % NUMERALS[index]
	texts.add_child(Kit.caps(label, Palette.GOLD, 14))
	texts.add_child(Kit.title(hall.name.replace(" ", "\n"), 54, Palette.EMERALD_TEXT))
	texts.add_child(Kit.body("Win 2 quick matches\nto claim the throne.", 20, Palette.EMERALD_MUTED))
	texts.add_child(_prize_chips(hall))

	var bottom := VBoxContainer.new()
	bottom.add_theme_constant_override("separation", 14)
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(bottom)
	bottom.add_child(_stepper(state, busy))
	bottom.add_child(_hero_button(hall, state, busy))
	stage.resized.connect(func() -> void:
		throne.position = Vector2(stage.size.x * 0.42, 40)
		throne.size = Vector2(stage.size.x * 0.6, stage.size.y * 0.62)
		bottom.position = Vector2(30, stage.size.y - 180)
		bottom.size = Vector2(stage.size.x - 60, 0)
	)
	return card


## The prize as two chips: coins and gems.
func _prize_chips(hall: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for spec in [["coin", WalletPill.short(hall.prize)], ["gem", "%d" % hall.gems]]:
		var chip := PanelContainer.new()
		var box := UiTheme.card(Color(1, 1, 1, 0.08), UiTheme.PILL, 0, Color(1, 1, 1, 0.12))
		box.content_margin_left = 10
		box.content_margin_right = 16
		box.content_margin_top = 6
		box.content_margin_bottom = 6
		chip.add_theme_stylebox_override("panel", box)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 6)
		chip.add_child(line)
		line.add_child(Icon.new(spec[0], 26))
		line.add_child(UiTheme.label(spec[1], 20, Color.WHITE, 800))
		row.add_child(chip)
	return row


## The knockout as three steps: Semifinal, Final, Throne; done ones in gold,
## the one you are on glowing.
func _stepper(state: String, busy: bool) -> Control:
	var done := 0
	if busy:
		done = 1 if App.cups.bracket.stage() == CupBracket.FINAL else 0
	elif state == "won":
		done = 3
	var current := done if busy else -1
	var steps := Control.new()
	steps.custom_minimum_size = Vector2(0, 62)
	steps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var labels := ["Semifinal", "Final", "Throne"]
	steps.draw.connect(func() -> void:
		var w := steps.size.x
		var xs := [24.0, w / 2.0, w - 24.0]
		for i in 2:
			var lit: bool = i < done
			steps.draw_line(Vector2(xs[i] + 18, 18), Vector2(xs[i + 1] - 18, 18), Palette.GOLD if lit else Color(1, 1, 1, 0.16), 4.0, true)
		for i in 3:
			var c := Vector2(xs[i], 18)
			if i == current:
				Smooth.circle(steps, c, 18, Color(Palette.GOLD, 0.3))
			if i < done:
				Smooth.circle(steps, c, 14, Palette.GOLD)
				Icon.paint(steps, "check" if i < 2 else "crown", Rect2(c - Vector2(9, 9), Vector2(18, 18)), Palette.ON_GOLD)
			else:
				Smooth.circle(steps, c, 14, Color(0.05, 0.12, 0.08))
				Smooth.ring(steps, c, 13, 2.5, Palette.GOLD if i == current else Color(1, 1, 1, 0.25))
			var font := UiTheme.caps_font()
			var text: String = labels[i].to_upper()
			var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
			var x := clampf(c.x - width / 2.0, 0.0, w - width)
			steps.draw_string(font, Vector2(x, 56), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Palette.GOLD if i < done or i == current else Color(1, 1, 1, 0.45))
	)
	return steps


func _hero_button(hall: Dictionary, state: String, busy: bool) -> Control:
	var button: CtaButton
	if busy:
		button = CtaButton.new("Continue cup", "primary", true, 88)
		button.pressed.connect(func() -> void: App.router.go(App.BRACKET))
	elif state == "locked":
		button = CtaButton.new("Need %s coins" % WalletPill.short(hall.entry), "ghost", false, 88)
		button.set_enabled(false)
	else:
		var entry := "Free" if hall.entry == 0 else WalletPill.short(hall.entry) + " c"
		button = CtaButton.new(("Play again · %s" if state == "won" else "Enter · %s") % entry, "primary", true, 88)
		button.set_enabled(not _busy())
		button.pressed.connect(func() -> void: _enter(hall.id))
	return button


# ---------- the road ----------

## The halls on a road: a node per hall joined by a line, gold where you have
## won, a glow on the hall you are up to; each hall's card beside its node.
func _road() -> Control:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	var here := _up_to()
	for i in Cups.HALLS.size():
		var hall: Dictionary = Cups.HALLS[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		var node := Control.new()
		node.custom_minimum_size = Vector2(88, 0)
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var state := _state(hall)
		var next_won: bool = i + 1 < Cups.HALLS.size() and _state(Cups.HALLS[i + 1]) == "won"
		var is_here: bool = hall.id == here
		var first := i == 0
		var last := i == Cups.HALLS.size() - 1
		node.draw.connect(func() -> void:
			var c := Vector2(node.size.x / 2.0, node.size.y / 2.0)
			if not first:
				node.draw_line(Vector2(c.x, -7), Vector2(c.x, c.y), Palette.GOLD if state == "won" else Palette.TRACK, 5.0, true)
			if not last:
				node.draw_line(Vector2(c.x, c.y), Vector2(c.x, node.size.y + 7), Palette.GOLD if state == "won" and next_won else Palette.TRACK, 5.0, true)
			if is_here:
				Smooth.circle(node, c, 40, Color(Palette.GOLD, 0.25))
			var fill := Palette.GOLD if state == "won" else (Palette.BRAND if is_here or state == "open" else Color("#d7d0c2"))
			Smooth.circle(node, c + Vector2(0, 3), 30, fill.darkened(0.3))
			Smooth.circle(node, c, 30, fill)
			Smooth.circle(node, c - Vector2(0, 11), 17, Color(1, 1, 1, 0.14))
			if state == "won":
				Icon.paint(node, "crown", Rect2(c - Vector2(17, 17), Vector2(34, 34)), Palette.ON_GOLD)
			elif state == "locked" and not is_here:
				Icon.paint(node, "lock", Rect2(c - Vector2(13, 13), Vector2(26, 26)), Color(1, 1, 1, 0.9))
			else:
				ScreenKit.centered_text(node, NUMERALS[i], c, 22, Color.WHITE, UiTheme.display_font())
		)
		row.add_child(node)
		row.add_child(_hall_card(hall, state, is_here))
		var wrap := MarginContainer.new()
		wrap.add_theme_constant_override("margin_bottom", 14)
		wrap.add_child(row)
		column.add_child(wrap)
		if is_here and not App.preferences.get_flag("reduced_motion"):
			node.resized.connect(func() -> void: node.pivot_offset = node.size / 2.0)
			var pulse := node.create_tween().set_loops()
			pulse.tween_property(node, "scale", Vector2(1.06, 1.06), 0.9).set_trans(Tween.TRANS_SINE)
			pulse.tween_property(node, "scale", Vector2.ONE, 0.9).set_trans(Tween.TRANS_SINE)
	return column


func _hall_card(hall: Dictionary, state: String, is_here: bool) -> CardButton:
	var card := Kit.card(false, 16)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 16)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(line)
	line.add_child(Arch.control("won" if state == "won" else ("open" if state == "open" or is_here else "locked"), 56, "R", true))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 4)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_child(texts)
	var name := UiTheme.label(hall.name, UiTheme.BODY - 3, Palette.TEXT, 700)
	name.clip_text = true
	texts.add_child(name)
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 6)
	meta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta.add_child(Icon.new("coin", 22))
	meta.add_child(UiTheme.label(WalletPill.short(hall.prize), 18, Palette.MUTED, 700))
	meta.add_child(Icon.new("gem", 18))
	meta.add_child(UiTheme.label(str(hall.gems), 18, Palette.MUTED, 700))
	texts.add_child(meta)
	var tag: Control
	if is_here:
		tag = ScreenKit.tag("YOU ARE HERE", Palette.GOLD, Palette.ON_GOLD, 12)
	elif state == "won":
		tag = ScreenKit.tag("WON ×%d" % App.profiles.profile.thrones[hall.id], Color(Palette.GOLD, 0.2), Palette.GOLD_TEXT, 12)
	else:
		tag = Kit.caps("Free" if hall.entry == 0 else WalletPill.short(hall.entry) + " c", Palette.TEXT if state == "open" else Palette.SUBTLE, 15)
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(tag)
	if state == "locked" and not is_here:
		card.modulate.a = 0.65
	card.pressed.connect(func() -> void: _select(hall.id))
	_cards[hall.id] = card
	return card


# ---------- the league ----------

func _league_card() -> Control:
	var state := App.tournament.state
	var tint := Color(WeeklyTournament.DIVISION_COLORS[state.division])
	var card := CardButton.new(Color("#3b2a5e"), 22, Color("#241a3c"), 30, 0.0)
	card.pressed.connect(func() -> void: App.router.go(App.TOURNAMENT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	row.add_child(Kit.tile("trophy", tint.darkened(0.15), 84))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 4)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(texts)
	texts.add_child(Kit.caps("Weekly league · %s" % WeeklyTournament.division_name(state.division), tint.lightened(0.2), 13))
	texts.add_child(UiTheme.label("Rank #%d · %d pts" % [App.tournament.rank(), state.points], UiTheme.BODY - 2, Color.WHITE, 700))
	texts.add_child(Kit.bar(App.tournament.progress(), tint, 8, Color(1, 1, 1, 0.12)))
	texts.add_child(Kit.body("Ends in %d days" % App.tournament.days_left(), 17, Color(1, 1, 1, 0.6)))
	var next := Icon.new("next", 28, Color(1, 1, 1, 0.7))
	next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(next)
	return card


func _enter(hall_id: String) -> void:
	if App.cups.active() and App.cups.bracket.stage() == CupBracket.DONE:
		App.cups.leave()
	if App.cups.enter(hall_id):
		App.feedback.reward()
		App.router.go(App.BRACKET)
	else:
		ScreenKit.toast(self, "Not enough coins for this cup", "coin")
