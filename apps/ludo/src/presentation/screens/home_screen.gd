extends Control
## Home, laid out as a game lobby: a greeting with the player's avatar and
## wallet; the season hero ("Roll. Rule. Repeat.") with a Play Now button;
## "Let's play" as big picture tiles (Play Online across the top, Vs Computer
## and Play with Friends side by side); and a row of round daily buttons for
## the lucky spin, missions, Royal Pass and Weekly League, each with a badge.

const DAILY := ["spin", "missions", "pass", "league"]
## Every card's content starts this far in from its left and top edges.
const PAD := 26.0

var _missions_sheet: Sheet
var _missions_list: VBoxContainer


func _ready() -> void:
	var profile := App.profiles.profile
	var column := ScreenKit.tab_page(self, App.HOME)
	column.add_child(_greeting(profile))
	var content := ScreenKit.scroller(column, 18)
	var grid := HBoxContainer.new()
	grid.add_theme_constant_override("separation", 14)
	grid.add_child(_tile("computer", "Vs Computer", "2–4 players · Offline", Palette.LUDO_BLUE, "AI"))
	grid.add_child(_tile("friends", "Play with Friends", "Pass & play", Palette.GOLD_DEEP, "2+"))
	var parts: Array = [
		_hero(),
		Kit.section("Choose your table", "Let's play", "More ways  ›", func() -> void: App.router.go(App.CUPS)),
		_online_tile(),
		grid,
		Kit.section("Every day", "Daily rewards"),
		_daily_row(),
	]
	for part in parts:
		content.add_child(part)
	Kit.reveal(parts)
	App.profiles.changed.connect(func(_p: Profile) -> void: _paint_missions())


func go_back() -> void:
	get_tree().quit()


func _greeting(profile: Profile) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var avatar := Kit.avatar(profile.name, 76, true, Color.WHITE, Palette.BRAND)
	avatar.mouse_filter = Control.MOUSE_FILTER_STOP
	avatar.gui_input.connect(func(event: InputEvent) -> void:
		var tap := event as InputEventMouseButton
		if tap != null and not tap.pressed:
			App.router.go(App.PROFILE)
	)
	row.add_child(avatar)
	var texts := VBoxContainer.new()
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", -2)
	texts.add_child(Kit.caps(_greeting_word(), Palette.SUBTLE, 14))
	var name := Kit.title(profile.name, 34)
	name.clip_text = true
	texts.add_child(name)
	row.add_child(texts)
	row.add_child(WalletPill.new())
	return row


static func _greeting_word() -> String:
	var hour: int = Time.get_datetime_dict_from_system().hour
	if hour < 12:
		return "Good morning"
	if hour < 17:
		return "Good afternoon"
	return "Good evening"


## The season hero: emerald with soft rings, the headline, a Play Now button,
## and the dice and board breaking out of the card.
func _hero() -> Control:
	var card := CardButton.new(Palette.NAVY_HERO_TOP, 0, Palette.NAVY_HERO_BOTTOM, 34, 0.0)
	card.custom_minimum_size = Vector2(0, 420)
	card.pressed.connect(_quick_play)
	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.clip_contents = true
	card.add_child(stage)
	var rings := Control.new()
	rings.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rings.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rings.draw.connect(func() -> void:
		var c := Vector2(rings.size.x * 0.8, rings.size.y * 0.55)
		Textures.draw_at(rings, Textures.soft(), c, rings.size.x * 0.45, Color(0.45, 0.8, 0.55, 0.18))
		for i in 3:
			Smooth.ring(rings, c, 110.0 + i * 70.0, 2.0, Color(1, 1, 1, 0.05))
	)
	stage.add_child(rings)
	var board := _art("iso_hero_board", Vector2(360, 292))
	stage.add_child(board)
	var dice := _art("iso_dice", Vector2(110, 110))
	stage.add_child(dice)
	var texts := VBoxContainer.new()
	texts.position = Vector2(PAD, PAD)
	texts.add_theme_constant_override("separation", 4)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(texts)
	texts.add_child(ScreenKit.tag("SEASON %02d" % App.profiles.season(), Color(1, 1, 1, 0.12), Palette.EMERALD_TEXT, 14))
	texts.add_child(Kit.title("Roll. Rule.", 54, Palette.EMERALD_TEXT))
	texts.add_child(Kit.title("Repeat.", 54, Palette.GOLD))
	texts.add_child(Kit.body("Classic Ludo, reimagined.", 20, Palette.EMERALD_MUTED))
	var play := PressButton.new("Play now", "primary", "play", 76, UiTheme.LABEL)
	play.position = Vector2(PAD, 0)
	play.size = Vector2(250, 76)
	play.pressed.connect(_quick_play)
	stage.add_child(play)
	stage.resized.connect(func() -> void:
		board.position = Vector2(stage.size.x - 330, stage.size.y - 300)
		dice.position = Vector2(stage.size.x - 128, 24)
		dice.pivot_offset = dice.size / 2.0
		play.position = Vector2(PAD, stage.size.y - 76 - PAD)
	)
	if not App.preferences.get_flag("reduced_motion"):
		var bob := dice.create_tween().set_loops()
		bob.tween_property(dice, "rotation", 0.14, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		bob.tween_property(dice, "rotation", -0.1, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		var float_board := board.create_tween().set_loops()
		float_board.tween_property(board, "position:y", -8.0, 2.0).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		float_board.tween_property(board, "position:y", 8.0, 2.0).as_relative().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return card


func _quick_play() -> void:
	App.router.go(App.MATCH, {"mode": "computer", "quick": true})


func _art(name: String, side: Vector2) -> TextureRect:
	var image := TextureRect.new()
	image.texture = Art.texture(name)
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.size = side
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return image


# ---------- let's play ----------

## Play Online, across the full width: red, a pulsing LIVE tag, the board
## peeking in from the right.
func _online_tile() -> Control:
	var tint := Palette.LUDO_RED
	var card := CardButton.new(tint.lightened(0.08), 0, tint.darkened(0.18), 30, 0.0)
	card.custom_minimum_size = Vector2(0, 250)
	card.pressed.connect(func() -> void: App.router.go(App.MATCH, {"mode": "online"}))
	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.clip_contents = true
	card.add_child(stage)
	var board := _art("iso_hero_board", Vector2(300, 244))
	stage.add_child(board)
	var texts := VBoxContainer.new()
	texts.position = Vector2(PAD, PAD)
	texts.add_theme_constant_override("separation", 6)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(texts)
	var live := Control.new()
	live.custom_minimum_size = Vector2(96, 30)
	live.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	live.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pulse := {"t": 0.0}
	live.draw.connect(func() -> void:
		Smooth.rounded_rect(live, Rect2(Vector2.ZERO, live.size), 15, Color(1, 1, 1, 0.2))
		Smooth.circle(live, Vector2(18, 15), 7.0 + 3.0 * pulse.t, Color(1, 1, 1, 0.3 * (1.0 - pulse.t)))
		Smooth.circle(live, Vector2(18, 15), 6, Color.WHITE)
		ScreenKit.centered_text(live, "LIVE", Vector2(58, 15), 15, Color.WHITE, UiTheme.font(800))
	)
	texts.add_child(live)
	if not App.preferences.get_flag("reduced_motion"):
		var beat := live.create_tween().set_loops()
		beat.tween_method(func(v: float) -> void:
			pulse.t = v
			live.queue_redraw()
		, 0.0, 1.0, 1.2)
	texts.add_child(Kit.title("Play Online", 46, Color.WHITE))
	texts.add_child(Kit.body("Quick match · Live players", 20, Color(1, 1, 1, 0.8)))
	var go := PressButton.new("Find match", "light", "online", 60, 18)
	go.custom_minimum_size.x = 190
	go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.add_child(go)
	stage.resized.connect(func() -> void: board.position = Vector2(stage.size.x - 250, (stage.size.y - board.size.y) / 2.0))
	return card


## A half-width mode tile: its colour, a glyph badge, its 3D pieces and name.
func _tile(mode: String, heading: String, hint: String, tint: Color, glyph: String) -> Control:
	var card := CardButton.new(tint.lightened(0.08), 0, tint.darkened(0.2), 30, 0.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 300)
	card.pressed.connect(func() -> void: App.router.go(App.MATCH, {"mode": mode}))
	var stage := Control.new()
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.clip_contents = true
	card.add_child(stage)
	# The 3D pieces, as [art, size, offset of its centre from the group's centre].
	var pieces: Array = []
	if mode == "computer":
		pieces = [["pawn_blue", Vector2(96, 128), Vector2(-52, 0)], ["iso_dice", Vector2(120, 120), Vector2(48, 8)]]
	else:
		pieces = [["pawn_red", Vector2(84, 112), Vector2(-74, -6)], ["pawn_green", Vector2(84, 112), Vector2(74, -6)], ["pawn_yellow", Vector2(96, 128), Vector2(0, 6)]]
	var nodes: Array = []
	for spec in pieces:
		var image := _art(spec[0], spec[1])
		stage.add_child(image)
		nodes.append([image, spec[2]])
	var badge := Kit.tile(glyph, Color(1, 1, 1, 0.22), 54)
	stage.add_child(badge)
	# The name sits at the foot of the tile, growing upwards.
	var texts := VBoxContainer.new()
	texts.add_theme_constant_override("separation", 2)
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	texts.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	texts.offset_left = PAD
	texts.offset_right = -PAD
	texts.offset_bottom = -PAD
	texts.grow_vertical = Control.GROW_DIRECTION_BEGIN
	stage.add_child(texts)
	var title := Kit.title(heading, 30, Color.WHITE)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texts.add_child(title)
	texts.add_child(Kit.body(hint, 17, Color(1, 1, 1, 0.8)))
	stage.resized.connect(func() -> void:
		# The group centres in the space between the badge row and the name.
		var top := PAD + 54.0
		var bottom := stage.size.y - PAD - 70.0
		var center := Vector2(stage.size.x / 2.0, (top + bottom) / 2.0)
		for entry in nodes:
			var image: TextureRect = entry[0]
			image.position = center + entry[1] - image.size / 2.0
			image.pivot_offset = image.size / 2.0
		badge.position = Vector2(PAD, PAD)
	)
	if not App.preferences.get_flag("reduced_motion") and not nodes.is_empty():
		var lead: TextureRect = nodes[0][0]
		var bob := lead.create_tween().set_loops()
		bob.tween_property(lead, "rotation", 0.08, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		bob.tween_property(lead, "rotation", -0.06, 1.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return card


# ---------- daily rewards ----------

func _daily_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for kind in DAILY:
		row.add_child(_daily_button(kind))
	return row


## A round button with an icon, its name under it and a badge when something
## is waiting (a free spin, missions to claim, pass tiers ready).
func _daily_button(kind: String) -> Control:
	var profile := App.profiles.profile
	var specs := {
		"spin": ["dice", "Lucky spin", Palette.GOLD_DEEP, "FREE" if App.profiles.daily_available() else ""],
		"missions": ["check", "Missions", Palette.BRAND, _missions_badge()],
		"pass": ["crown", "Royal Pass", Palette.PURPLE, str(App.profiles.claimable_count()) if App.profiles.claimable_count() > 0 else "T%d" % RoyalPass.tier_reached(profile.pass_xp)],
		"league": ["trophy", "League", Palette.LUDO_BLUE, "#%d" % App.tournament.rank()],
	}
	var spec: Array = specs[kind]
	var cell := Control.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.custom_minimum_size = Vector2(0, 150)
	cell.mouse_filter = Control.MOUSE_FILTER_STOP
	var badge: String = spec[3]
	var urgent: bool = (kind == "spin" and badge != "") or (kind == "missions" and badge.begins_with("!")) or (kind == "pass" and App.profiles.claimable_count() > 0)
	var press := {"s": 1.0}
	cell.draw.connect(func() -> void:
		var c := Vector2(cell.size.x / 2.0, 52)
		var r: float = 46.0 * press.s
		Smooth.circle(cell, c + Vector2(0, 4), r, Color(spec[2]).darkened(0.3))
		Smooth.circle(cell, c, r, spec[2])
		Smooth.circle(cell, c - Vector2(0, r * 0.4), r * 0.55, Color(1, 1, 1, 0.12))
		Icon.paint(cell, spec[0], Rect2(c - Vector2(22, 22), Vector2(44, 44)), Color.WHITE)
		ScreenKit.centered_text(cell, spec[1], Vector2(c.x, 124), 18, Palette.TEXT, UiTheme.font(700))
		if badge != "":
			var text := badge.trim_prefix("!")
			var font := UiTheme.font(800)
			var w := maxf(30.0, font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 16.0)
			var pill := Rect2(Vector2(c.x + 18, 4), Vector2(w, 26))
			Smooth.rounded_rect(cell, pill.grow(2), 15, Palette.PAGE_TOP)
			Smooth.rounded_rect(cell, pill, 13, Palette.DANGER if urgent else Palette.TEXT)
			ScreenKit.centered_text(cell, text, pill.get_center(), 14, Color.WHITE, font)
	)
	cell.gui_input.connect(func(event: InputEvent) -> void:
		var tap := event as InputEventMouseButton
		if tap == null or tap.button_index != MOUSE_BUTTON_LEFT:
			return
		var tween := cell.create_tween()
		tween.tween_method(func(v: float) -> void:
			press.s = v
			cell.queue_redraw()
		, press.s, 0.9 if tap.pressed else 1.0, 0.08 if tap.pressed else 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if not tap.pressed:
			App.feedback.tap()
			_open_daily(kind)
	)
	if urgent and not App.preferences.get_flag("reduced_motion"):
		cell.resized.connect(func() -> void: cell.pivot_offset = cell.size / 2.0)
		var nudge := cell.create_tween().set_loops()
		nudge.tween_interval(2.4)
		nudge.tween_property(cell, "rotation", 0.06, 0.08)
		nudge.tween_property(cell, "rotation", -0.06, 0.12)
		nudge.tween_property(cell, "rotation", 0.0, 0.1)
	return cell


## "2/3", or "!1" when a finished mission is waiting to be claimed.
func _missions_badge() -> String:
	var list := App.profiles.missions()
	var claimable := list.filter(func(m: Array) -> bool: return m[1] >= m[0].target and not m[2]).size()
	if claimable > 0:
		return "!%d" % claimable
	var done := list.filter(func(m: Array) -> bool: return m[2]).size()
	return "%d/%d" % [done, list.size()]


func _open_daily(kind: String) -> void:
	match kind:
		"spin":
			if not App.profiles.daily_available():
				ScreenKit.toast(self, "Come back tomorrow for another spin", "dice")
				return
			var wheel := SpinWheel.new()
			wheel.closed.connect(func() -> void: App.router.reload())
			add_child(wheel)
		"missions":
			_missions_sheet = Sheet.new("Daily missions")
			_missions_list = VBoxContainer.new()
			_missions_list.add_theme_constant_override("separation", 18)
			_missions_sheet.add(_missions_list)
			_paint_missions()
			_missions_sheet.closed.connect(func() -> void: App.router.reload())
			add_child(_missions_sheet)
		"pass":
			App.router.go(App.PASS)
		"league":
			App.router.go(App.TOURNAMENT)


func _paint_missions() -> void:
	if _missions_list == null or not is_instance_valid(_missions_list):
		return
	for child in _missions_list.get_children():
		child.queue_free()
	for entry in App.profiles.missions():
		_missions_list.add_child(_mission_row(entry[0], entry[1], entry[2]))


func _mission_row(mission: Dictionary, progress: int, claimed: bool) -> Control:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 14)
	var complete: bool = progress >= mission.target
	line.add_child(Kit.tile("check" if complete else "flag", Palette.GREEN_FILL if complete else Palette.SURFACE_HIGH, 60, Color.WHITE if complete else Palette.SUBTLE))
	var texts := VBoxContainer.new()
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.add_theme_constant_override("separation", 6)
	line.add_child(texts)
	texts.add_child(Kit.body(mission.title, 21, Palette.TEXT, true))
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 10)
	var bar := Kit.bar(float(progress) / mission.target, Palette.GREEN_FILL if complete else Palette.GOLD, 10)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	meta.add_child(bar)
	meta.add_child(Kit.caps("%d/%d · +%d c" % [mini(progress, mission.target), mission.target, mission.coins], Palette.SUBTLE, 13))
	texts.add_child(meta)
	if claimed:
		var tag := ScreenKit.tag("CLAIMED", Color(Palette.GREEN_FILL, 0.16), Palette.GREEN, 14)
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(tag)
	elif complete:
		var claim := PressButton.new("Claim", "primary", "", 56, UiTheme.CAPTION)
		claim.custom_minimum_size.x = 104
		claim.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		claim.pressed.connect(func() -> void:
			if App.profiles.claim_mission(mission.id):
				App.feedback.reward()
				Sparkle.burst(self, claim.get_global_rect().get_center() - global_position, Palette.GOLD, 28, 46)
		)
		line.add_child(claim)
	return line
