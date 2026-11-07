extends Control
## The table finder for every way to play: "online" (Quick Match), "computer"
## and "friends" (pass and play). A glowing dice sits in rings with the
## players orbiting it; below, "Find your table", the number of players and the
## rules, then the big gold button. Online play searches with the orbit
## spinning up; until online tables open it seats the computer instead and says
## so. Params: {"mode": String, "friend": String (a friend's name to seat),
## "rule": String (a GameVariant, or "teams", to pick first), "players": int
## (2 to 4), "difficulty": int (0 relaxed, 1 smart)}.

const MODES := [
	[GameVariant.CLASSIC, "Classic", "All 4 home"],
	[GameVariant.QUICK1, "Quick", "1 coin home"],
	[GameVariant.QUICK2, "Quick 2", "2 coins home"],
	[GameVariant.KILL, "Kill & Go", "Capture first"],
	[GameVariant.POINTS, "Points", "12 turns"],
	["teams", "2v2", "Team up"],
]

var _mode := "computer"
var _friend := ""
var _players := 4
var _rules := 0
var _difficulty := 1
var _orbit: Control
var _spin := 0.3
var _angle := 0.0
var _searching := false
var _status: Label
var _players_count: Label
var _find: CtaButton
var _player_row: Segmented


func setup(params: Dictionary) -> void:
	_mode = params.get("mode", "computer")
	_friend = params.get("friend", "")
	if params.get("quick", false):
		_rules = 1
		_players = 2
	var rule: String = params.get("rule", "")
	for i in MODES.size():
		if MODES[i][0] == rule:
			_rules = i
	if rule == "teams":
		_players = 4
	elif params.has("players"):
		_players = clampi(int(params.players), 2, 4)
	if params.has("difficulty"):
		_difficulty = int(params.difficulty)


func _ready() -> void:
	add_child(EmeraldBackdrop.new(Vector2(0.5, 0.25), false))
	var column := Kit.page(self, 14, 20)
	var titles := {"online": "Quick Match", "computer": "Vs Computer", "friends": "Play with Friends"}
	column.add_child(Kit.header(titles.get(_mode, "Quick Match"), "back", go_back, _open_menu, true))

	_orbit = Control.new()
	_orbit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_orbit.custom_minimum_size = Vector2(0, 360)
	_orbit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_orbit.draw.connect(_draw_orbit)
	column.add_child(_orbit)

	var intro := Kit.vbox(6)
	var ready := Kit.caps("Ready when you are" if _mode != "friends" else "Same phone, new rivals", Palette.GOLD, 15)
	ready.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.add_child(ready)
	var heading := Kit.title("Find your table" if _mode == "online" else ("Set your table" if _mode == "computer" else "Gather round"), 52, Palette.EMERALD_TEXT)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.add_child(heading)
	_status = Kit.body(_subtitle(), 21, Palette.EMERALD_MUTED, true)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.add_child(_status)
	column.add_child(intro)

	var players_head := HBoxContainer.new()
	var players_label := Kit.caps("Players", Palette.GOLD, 15)
	players_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	players_head.add_child(players_label)
	_players_count = Kit.caps(str(_players), Palette.EMERALD_TEXT, 15)
	players_head.add_child(_players_count)
	column.add_child(players_head)
	_player_row = Segmented.new([2, 3, 4], _players - 2, "chips", [], 82)
	_player_row.changed.connect(func(i: int) -> void:
		_players = i + 2
		if MODES[_rules][0] == "teams" and _players != 4:
			_players = 4
			_player_row.select(2)
		_players_count.text = str(_players)
		_orbit.queue_redraw()
	)
	column.add_child(_player_row)
	var rules := ChipGrid.new(MODES.map(func(m: Array) -> String: return m[1]), MODES.map(func(m: Array) -> String: return m[2]), _rules, 3, true, 92)
	rules.changed.connect(func(i: int) -> void:
		_rules = i
		if MODES[i][0] == "teams":
			_player_row.select(2)
	)
	column.add_child(rules)
	if _mode == "computer":
		var level := Segmented.new(["Relaxed", "Smart"], _difficulty, "dark", ["Easy rivals", "Plays to win"], 84)
		level.changed.connect(func(i: int) -> void: _difficulty = i)
		column.add_child(level)

	_find = CtaButton.new({"online": "Find match", "computer": "Start match", "friends": "Start game"}.get(_mode, "Find match"), "play", true, 100)
	_find.pressed.connect(_on_find)
	column.add_child(_find)
	var note := Kit.body("✓  Secure random dice · Fair play" if _mode != "friends" else "✓  Pass the phone on each turn", 18, Palette.EMERALD_MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(note)
	Kit.reveal([intro, players_head, _player_row, rules, _find, note])


func go_back() -> void:
	App.router.go(App.HOME)


func _subtitle() -> String:
	match _mode:
		"online":
			return "We match you by skill and connection quality."
		"computer":
			return "Pick your rivals and the rules. You sit bottom-left."
	return "Everyone plays on this phone. Pass it on each turn." if _friend == "" else "You and %s on this phone, plus anyone else nearby." % _friend


func _process(delta: float) -> void:
	_spin = lerpf(_spin, 2.4 if _searching else 0.3, minf(1.0, delta * 2.0))
	_angle += _spin * delta
	_orbit.queue_redraw()


## The dice glowing in its rings, and a bubble for each other player circling it.
func _draw_orbit() -> void:
	var c := _orbit.size / 2.0
	var r := minf(c.x, c.y) * 0.92
	for i in 3:
		Smooth.ring(_orbit, c, r * (0.42 + i * 0.29), 1.5, Color(1, 1, 1, 0.07 - i * 0.015))
	Textures.draw_at(_orbit, Textures.soft(), c, r * 0.65, Color(0.4, 0.8, 0.5, 0.25 + (0.15 if _searching else 0.0)))
	Smooth.circle(_orbit, c, r * 0.36, Color(0.06, 0.14, 0.1))
	Smooth.ring(_orbit, c, r * 0.36, 6, Color(Palette.GOLD, 0.35))
	var dice := Rect2(c - Vector2(r, r) * 0.2, Vector2(r, r) * 0.4)
	_orbit.draw_set_transform(c, sin(_angle * 0.7) * 0.15, Vector2.ONE)
	Smooth.rounded_rect(_orbit, Rect2(-dice.size / 2.0 + Vector2(0, 5), dice.size), dice.size.x * 0.22, Color(0.02, 0.06, 0.04))
	Smooth.rounded_rect(_orbit, Rect2(-dice.size / 2.0, dice.size), dice.size.x * 0.22, Color("#1f3a2c"))
	for p in [Vector2(-0.26, -0.26), Vector2(0.26, -0.26), Vector2(-0.26, 0), Vector2(0.26, 0), Vector2(-0.26, 0.26), Vector2(0.26, 0.26)]:
		Smooth.circle(_orbit, p * dice.size.x, dice.size.x * 0.09, Palette.GOLD)
	_orbit.draw_set_transform(Vector2.ZERO)
	var names := _rival_names()
	for i in names.size():
		var a := _angle + TAU * i / names.size() - PI / 2.0
		var at := c + Vector2(cos(a), sin(a)) * r * (0.7 + 0.04 * sin(_angle * 2.0 + i))
		var bubble := 30.0
		Smooth.circle(_orbit, at, bubble + 5, Color(1, 1, 1, 0.12))
		Smooth.circle(_orbit, at, bubble, Palette.avatar_color(names[i]))
		ScreenKit.centered_text(_orbit, Kit.initials(names[i]), at, 18, Color.WHITE, UiTheme.font(800))


func _rival_names() -> Array:
	var names := ["Neha K.", "Sam Lee", "Jade D."]
	if _mode == "friends" and _friend != "":
		names[0] = _friend
	return names.slice(0, _players - 1)


func _on_find() -> void:
	var setup := MatchSetup.new()
	setup.players = _players
	var rule: String = MODES[_rules][0]
	setup.teams = rule == "teams"
	setup.variant = GameVariant.CLASSIC if setup.teams else rule
	setup.vs_computer = _mode != "friends"
	setup.difficulty = MatchSetup.EASY if _difficulty == 0 else MatchSetup.SMART
	if _mode == "friends":
		setup.names.assign([App.profiles.profile.name, _friend])
	if _mode != "online":
		App.router.go(App.GAME, {"setup": setup})
		return
	# Online tables are not open yet: search for a moment, then say so and seat
	# the computer.
	_searching = true
	_find.set_enabled(false)
	_status.text = "Looking for players…"
	App.feedback.whoosh()
	await get_tree().create_timer(2.2).timeout
	if not is_inside_tree():
		return
	_status.text = "Online tables open soon. Seating computer players."
	App.feedback.turn()
	await get_tree().create_timer(1.2).timeout
	if is_inside_tree():
		App.router.go(App.GAME, {"setup": setup})


func _open_menu() -> void:
	Sheet.text_page(self, "How tables work", [
		["Players", "2 to 4 seats. In 2v2, partners sit opposite and win together."],
		["Rules", "Classic: bring all four coins home. Quick: the first coin home wins. Points: twelve turns, the highest score wins."],
		["Fair dice", "Every roll comes from a secure random source. Nothing you buy changes your odds."],
	])
