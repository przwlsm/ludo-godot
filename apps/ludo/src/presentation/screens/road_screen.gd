extends Control
## The Royal Road arena: the eight cup halls as zones on a 3D map, from the
## free Village Cup by the START flag to the Legends Cup on the golden Summit.
## Each is a four-player knockout (semifinal, then final) played as heads-up
## Quick 2 games. Tapping a zone shows its prize and entry below the map, and
## enters it; a cup still running can be continued.

var _map: ArenaMap
var _panel: PanelContainer
var _selected := ""


func _ready() -> void:
	var column := ScreenKit.page(self)
	column.add_child(Kit.header("Royal Road map", "back", go_back))

	_map = ArenaMap.new()
	_map.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_map.zone_selected.connect(_select)
	column.add_child(_map)

	if _busy():
		var resume := PressButton.new("Continue your %s" % Cups.hall(App.cups.bracket.hall_id).name, "primary", "play", 88, UiTheme.BODY)
		resume.pressed.connect(func() -> void: App.router.go(App.BRACKET))
		column.add_child(resume)

	_panel = PanelContainer.new()
	column.add_child(_panel)
	_select(_here())
	Motion.rise_in([_panel], 0.0, 0.5)


func go_back() -> void:
	App.router.go(App.CUPS)


func _busy() -> bool:
	return App.cups.active() and App.cups.bracket.stage() != CupBracket.DONE


## Each hall's state on the map: won (a throne claimed), open (affordable) or locked.
func _states() -> Dictionary:
	var profile := App.profiles.profile
	var out := {}
	for hall: Dictionary in Cups.HALLS:
		if profile.thrones.get(hall.id, 0) > 0:
			out[hall.id] = "won"
		elif profile.coins >= hall.entry:
			out[hall.id] = "open"
		else:
			out[hall.id] = "locked"
	return out


## The hall the player is up to: the cup in progress, else the first open
## hall not yet won, else the highest open one.
func _here() -> String:
	if _busy():
		return App.cups.bracket.hall_id
	var states := _states()
	var best: String = Cups.HALLS[0].id
	for hall: Dictionary in Cups.HALLS:
		if states[hall.id] == "open":
			return hall.id
		if states[hall.id] == "won":
			best = hall.id
	return best


func _select(hall_id: String) -> void:
	_selected = hall_id
	_map.show_state(_states(), hall_id, _here())
	for child in _panel.get_children():
		child.queue_free()
	_panel.add_theme_stylebox_override("panel", UiTheme.card())
	_panel.add_child(_hall_details(Cups.hall(hall_id)))


func _hall_details(hall: Dictionary) -> Control:
	var profile := App.profiles.profile
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	var wins: int = profile.thrones.get(hall.id, 0)
	row.add_child(ThroneArt.new(hall.id, wins > 0, 104))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.add_theme_constant_override("separation", 4)
	row.add_child(texts)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	head.add_child(UiTheme.label(hall.name, UiTheme.BODY, Palette.TEXT, 800))
	if wins > 0:
		head.add_child(ScreenKit.tag("WON ×%d" % wins, Palette.GOLD, Palette.ON_GOLD, 17))
	texts.add_child(head)
	texts.add_child(_money_line("Prize", hall.prize, hall.gems))
	texts.add_child(UiTheme.label("Entry: %s · 4-player knockout" % ("Free" if hall.entry == 0 else CurrencyChip.format(hall.entry) + " coins"), UiTheme.CAPTION - 2, Palette.SUBTLE))

	var affordable: bool = profile.coins >= hall.entry
	var enter := PressButton.new("Enter" if affordable else "Locked", "success" if affordable else "quiet", "", 76, UiTheme.LABEL)
	enter.custom_minimum_size.x = 136
	enter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	enter.set_enabled(affordable and not _busy())
	enter.pressed.connect(func() -> void: _enter(hall.id))
	row.add_child(enter)
	return row


func _money_line(label: String, coins: int, gems: int) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 6)
	line.add_child(UiTheme.label(label + ":", UiTheme.CAPTION, Palette.SUBTLE))
	line.add_child(Icon.new("coin", 26))
	line.add_child(UiTheme.label(CurrencyChip.format(coins), UiTheme.CAPTION, Palette.TEXT, 800))
	line.add_child(Icon.new("gem", 24))
	line.add_child(UiTheme.label(str(gems), UiTheme.CAPTION, Palette.TEXT, 800))
	return line


func _enter(hall_id: String) -> void:
	if App.cups.active() and App.cups.bracket.stage() == CupBracket.DONE:
		App.cups.leave()
	if App.cups.enter(hall_id):
		App.feedback.reward()
		App.router.go(App.BRACKET)
	else:
		ScreenKit.toast(self, "Not enough coins for this cup", "coin")
