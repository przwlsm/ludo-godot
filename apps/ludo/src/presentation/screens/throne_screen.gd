extends Control
## Throne Hall: one hall's throne on its dais under tall arches, turning
## slowly (drag to spin). Its hall number and name, how many thrones are
## collected, the hall's reward, and the way back to the Royal Road. The last
## hall, the Hall of Legends, is the default. Params: {"hall": String}.

var _hall_id := "legends"


func setup(params: Dictionary) -> void:
	_hall_id = params.get("hall", "legends")


func _ready() -> void:
	var hall: Dictionary = Cups.hall(_hall_id) if Cups.hall(_hall_id) != null else Cups.HALLS[Cups.HALLS.size() - 1]
	var index := Cups.HALLS.find(hall)
	var profile := App.profiles.profile
	var won: bool = profile.thrones.has(hall.id)
	add_child(EmeraldBackdrop.new(Vector2(0.5, 0.48), false))
	var arches := Control.new()
	arches.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arches.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arches.draw.connect(func() -> void:
		var c := Vector2(arches.size.x / 2.0, arches.size.y * 0.5)
		for i in 3:
			var w := arches.size.x * (0.55 + i * 0.18)
			var rect := Rect2(Vector2(c.x - w / 2.0, c.y - w * 0.62), Vector2(w, w * 1.1))
			arches.draw_arc(Vector2(c.x, rect.position.y + w / 2.0), w / 2.0, PI, TAU, 64, Color(1, 1, 1, 0.06 - i * 0.015), 2.0, true)
			arches.draw_line(Vector2(rect.position.x, rect.position.y + w / 2.0), Vector2(rect.position.x, rect.end.y), Color(1, 1, 1, 0.06 - i * 0.015), 2.0, true)
			arches.draw_line(Vector2(rect.end.x, rect.position.y + w / 2.0), Vector2(rect.end.x, rect.end.y), Color(1, 1, 1, 0.06 - i * 0.015), 2.0, true)
	)
	add_child(arches)
	var column := Kit.page(self, 14, 20)
	column.add_child(Kit.header("Throne Hall", "back", go_back, func() -> void: App.router.go(App.COLLECTION), true))
	column.add_child(Kit.caps("Royal Road · Hall %s" % ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"][index], Palette.GOLD, 15))
	var name := Kit.title(hall.name.replace(" of ", " of\n") if hall.name.length() > 12 else hall.name, 60, Palette.EMERALD_TEXT)
	column.add_child(name)
	column.add_child(Kit.body("The final throne. Earned, never bought." if index == Cups.HALLS.size() - 1 else "Win the %s to claim this throne." % hall.name, 20, Palette.EMERALD_MUTED))
	var stage := Showcase3D.new(Showpieces.throne(true), 10.5, 1.8)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.custom_minimum_size = Vector2(0, 460)
	column.add_child(stage)

	var count := profile.thrones.size()
	var status := Kit.panel(true, 26, 22)
	var line := HBoxContainer.new()
	status.add_child(line)
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 2)
	line.add_child(texts)
	texts.add_child(Kit.caps("Collection status", Palette.EMERALD_MUTED, 13))
	texts.add_child(UiTheme.label("%d of %d thrones" % [count, Cups.HALLS.size()], UiTheme.BODY - 1, Palette.EMERALD_TEXT, 700))
	var percent := HBoxContainer.new()
	percent.add_theme_constant_override("separation", 8)
	var dot := Control.new()
	dot.custom_minimum_size = Vector2(16, 16)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.draw.connect(func() -> void: Smooth.circle(dot, dot.size / 2.0, 7, Palette.GOLD))
	percent.add_child(dot)
	percent.add_child(UiTheme.label("%d%%" % roundi(100.0 * count / Cups.HALLS.size()), UiTheme.BODY, Palette.GOLD, 700))
	percent.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(percent)
	column.add_child(status)

	var reward := Kit.card(true, 18)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward.add_child(row)
	var badge := Kit.tile("R", Palette.EMERALD_CARD_HIGH, 76, Palette.GOLD)
	row.add_child(badge)
	var reward_texts := VBoxContainer.new()
	reward_texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reward_texts.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_texts.add_theme_constant_override("separation", 2)
	reward_texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(reward_texts)
	reward_texts.add_child(Kit.caps("Hall reward", Palette.EMERALD_MUTED, 13))
	reward_texts.add_child(UiTheme.label("%s's Throne" % Kit.hall_short(hall), UiTheme.BODY - 2, Palette.EMERALD_TEXT, 700))
	reward_texts.add_child(Kit.body("%s coins · %d gems" % [WalletPill.short(hall.prize), hall.gems], 18, Palette.EMERALD_MUTED))
	var state := Kit.caps("Won ×%d" % profile.thrones[hall.id] if won else "Locked", Palette.GOLD if won else Palette.EMERALD_MUTED, 13)
	state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(state)
	reward.pressed.connect(func() -> void: App.router.go(App.CUPS))
	column.add_child(reward)
	var road := CtaButton.new("View Royal Road", "primary", true, 96)
	road.pressed.connect(func() -> void: App.router.go(App.CUPS))
	column.add_child(road)
	Kit.reveal([name, stage, status, reward, road])


func go_back() -> void:
	App.router.go(App.CUPS)
