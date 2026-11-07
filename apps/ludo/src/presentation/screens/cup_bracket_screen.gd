extends Control
## The player's cup, in its hall's own colours: the hall's throne on its lit
## stage, the knockout (two semifinals, then the final) as glass match cards,
## and the button for your next game. When the cup ends, the ceremony: as
## champion the throne rises into the light with rays, sparkles and confetti
## while the prize counts up; otherwise the throne waits in shadow, with what
## you earned and a way to try again.

const SEAT_COLORS := [Color("#d0574e"), Color("#3f9a62"), Color("#e6b33f"), Color("#4a7cad")]
const STAGE_HEIGHT := 400.0

var _hall: Dictionary
var _style: Dictionary
var _accent: Color


func _ready() -> void:
	var bracket := App.cups.bracket
	if bracket == null:
		App.router.go.call_deferred(App.CUPS)
		return
	_hall = Cups.hall(bracket.hall_id)
	_style = ThroneStyles.of(_hall.id)
	_accent = Color(_style.accent)
	var background := ScreenKit.gradient_rect(Color(_style.top), Color(_style.bottom), 0.0)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var column := Kit.page(self, 14, 20)
	column.add_child(Kit.header(_hall.name, "back", go_back, Callable(), true))
	var content := ScreenKit.scroller(column, 14)
	var placement := bracket.placement()

	var stage := _stage(bracket.hall_id, placement)
	content.add_child(stage)
	var heading := _heading(bracket, placement)
	content.add_child(heading)
	var parts: Array = [stage, heading]
	if placement > 0:
		var prize := _payout()
		if prize != null:
			content.add_child(prize)
			parts.append(prize)
	for part: Control in [
		Kit.caps("Semifinals", _accent, 14),
		_match_card("Semifinal 1", bracket, [0, 1], bracket.semi_winners[0], false),
		_match_card("Semifinal 2", bracket, [2, 3], bracket.semi_winners[1], false),
		Kit.caps("Final", _accent, 14),
		_match_card("Final", bracket, bracket.finalists() if not bracket.finalists().is_empty() else [-1, -1], bracket.final_winner, true),
	]:
		content.add_child(part)
		parts.append(part)
	Kit.reveal(parts)
	for button in _actions(bracket, placement):
		column.add_child(button)
	if placement == 1:
		_celebrate.call_deferred(stage, heading)


func go_back() -> void:
	if App.cups.active() and App.cups.bracket.stage() == CupBracket.DONE:
		App.cups.leave()
	App.router.go(App.CUPS)


func _play() -> void:
	var setup := MatchSetup.new()
	setup.players = 2
	setup.variant = Cups.VARIANT
	setup.vs_computer = true
	setup.difficulty = MatchSetup.SMART
	App.router.go(App.GAME, {"setup": setup, "cup": true})


# ---------- the stage ----------

## The hall's throne on its stage: a glow and floor in the hall's accent,
## golden rays behind a champion, the throne in shadow after a loss.
func _stage(hall_id: String, placement: int) -> Control:
	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, STAGE_HEIGHT)
	stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lost := placement > 1
	var glow := Control.new()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow.draw.connect(func() -> void:
		var c := glow.size / 2.0 + Vector2(0, 10)
		Textures.draw_at(glow, Textures.soft(), c, minf(glow.size.x, glow.size.y) * 0.5, Color(_accent, 0.12 if lost else 0.3))
		for i in 3:
			Smooth.ring(glow, c, 110.0 + i * 62.0, 1.5, Color(1, 1, 1, 0.06 - i * 0.012))
		Textures.draw_at(glow, Textures.soft(), Vector2(c.x, glow.size.y - 34), Vector2(230, 36), Color(0, 0, 0, 0.4))
	)
	stage.add_child(glow)
	if placement == 1:
		var rays := ScreenKit.rays(Palette.GOLD, 0.5)
		rays.name = "Rays"
		rays.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stage.add_child(rays)
	var throne := Showcase3D.new(ThroneModel.build(hall_id), 11.3, 2.15)
	throne.name = "Throne"
	throne.rim_color = _accent
	throne.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if lost:
		throne.modulate = Color(0.5, 0.52, 0.55)
	stage.add_child(throne)
	return stage


## What this moment is: the round you are in, or how the cup ended.
func _heading(bracket: CupBracket, placement: int) -> Control:
	var box := Kit.vbox(6, true)
	var caption := "Royal Road cup"
	var title := "Semifinal" if bracket.stage() == CupBracket.SEMI else "The final"
	var line := "Win this game to reach the final." if bracket.stage() == CupBracket.SEMI else "One more win and the throne is yours."
	var winner: String = bracket.names[bracket.final_winner] if bracket.final_winner > 0 else ""
	match placement:
		1:
			caption = "Throne claimed"
			title = "Champion!"
			line = "The %s throne is yours." % _hall.name
		2:
			caption = "Cup over"
			title = "Runner-up"
			line = "%s took the final. So close." % winner
		3:
			caption = "Cup over"
			title = "Out in the semifinal"
			line = "%s went on to win the cup." % winner
	for part: Label in [Kit.caps(caption, Palette.GOLD if placement == 1 else _accent, 14), Kit.title(title, 54 if placement == 1 else 44, Palette.GOLD if placement == 1 else Color.WHITE), Kit.body(line, 20, Color(1, 1, 1, 0.75), true)]:
		part.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(part)
	box.name = "Heading"
	return box


## What the finished cup paid, as glass chips whose numbers count up.
func _payout() -> Control:
	var paid := App.cups.payout()
	if paid.is_empty():
		return null
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for reward in paid:
		var chip := PanelContainer.new()
		var box := UiTheme.card(Color(1, 1, 1, 0.1), UiTheme.PILL, 0, Color(1, 1, 1, 0.16))
		box.set_border_width_all(1)
		box.content_margin_left = 16
		box.content_margin_right = 22
		box.content_margin_top = 8
		box.content_margin_bottom = 8
		chip.add_theme_stylebox_override("panel", box)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var line := Kit.hbox(8)
		chip.add_child(line)
		line.add_child(Icon.new("gem" if reward.kind == Reward.GEMS else "coin", 32))
		var amount := Kit.title("+0", 32, Palette.GOLD)
		line.add_child(amount)
		row.add_child(chip)
		var total: int = reward.amount
		if App.preferences.get_flag("reduced_motion"):
			amount.text = "+" + CurrencyChip.format(total)
		else:
			var count := amount.create_tween()
			count.tween_interval(0.5)
			count.tween_method(func(value: float) -> void: amount.text = "+" + CurrencyChip.format(int(value)), 0.0, float(total), 1.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return row


# ---------- the bracket ----------

func _match_card(title: String, bracket: CupBracket, seats: Array, winner: int, final: bool) -> Control:
	var card := PanelContainer.new()
	var box := UiTheme.card(Color(1, 1, 1, 0.07), 26, 0, Color(Palette.GOLD, 0.6) if final else Color(1, 1, 1, 0.12))
	box.set_border_width_all(2 if final else 1)
	box.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", box)
	var column := Kit.vbox(10)
	card.add_child(column)
	var head := HBoxContainer.new()
	var label := Kit.caps(title, Palette.GOLD if final else Color(1, 1, 1, 0.6), 13)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(label)
	if seats.has(0) and winner < 0:
		head.add_child(ScreenKit.tag("YOUR GAME", Palette.GOLD, Palette.ON_GOLD, 13))
	column.add_child(head)
	for i in 2:
		column.add_child(_seat_row(bracket, seats[i], winner))
		if i == 0:
			var versus := Kit.caps("vs", Color(1, 1, 1, 0.35), 12)
			versus.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			column.add_child(versus)
	return card


func _seat_row(bracket: CupBracket, seat: int, winner: int) -> Control:
	var row := Kit.hbox(14)
	if seat < 0:
		var empty := Control.new()
		empty.custom_minimum_size = Vector2(56, 56)
		empty.draw.connect(func() -> void: Smooth.ring(empty, empty.size / 2.0, 25, 2.0, Color(1, 1, 1, 0.25)))
		row.add_child(empty)
		var waiting := Kit.body("Waiting for the semifinals", 19, Color(1, 1, 1, 0.45))
		waiting.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(waiting)
		return row
	var name: String = App.profiles.profile.name if seat == 0 else bracket.names[seat]
	var out := winner >= 0 and seat != winner
	var avatar := Kit.avatar(name, 56, false, Palette.GOLD if seat == 0 else Color.TRANSPARENT, SEAT_COLORS[seat])
	if out:
		avatar.modulate.a = 0.45
	row.add_child(avatar)
	var label := UiTheme.label("You" if seat == 0 else name, UiTheme.BODY - 2, Color(1, 1, 1, 0.45) if out else Color.WHITE, 800 if seat == winner else 600)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(label)
	if seat == winner:
		var mark := Icon.new("check", 32, Palette.GOLD)
		mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(mark)
	return row


# ---------- the way on ----------

func _actions(bracket: CupBracket, placement: int) -> Array:
	var out := []
	match bracket.stage():
		CupBracket.SEMI, CupBracket.FINAL:
			var play := CtaButton.new("Play semifinal" if bracket.stage() == CupBracket.SEMI else "Play the final", "primary", true, 92)
			play.pressed.connect(_play)
			out.append(play)
		_:
			var main: CtaButton
			if placement == 1:
				main = CtaButton.new("See your throne", "primary", true, 92)
				main.pressed.connect(func() -> void:
					var id: String = _hall.id
					App.cups.leave()
					App.router.go(App.THRONE, {"hall": id})
				)
			else:
				var entry := "Free" if _hall.entry == 0 else WalletPill.short(_hall.entry) + " c"
				main = CtaButton.new("Try again · %s" % entry, "primary", true, 92)
				main.pressed.connect(_try_again)
			out.append(main)
			var back := CtaButton.new("Back to Royal Road", "ghost", false, 76)
			back.pressed.connect(go_back)
			out.append(back)
	return out


func _try_again() -> void:
	var short: int = _hall.entry - App.profiles.profile.coins
	if short > 0:
		add_child(CoinsSheet.new(self, short, _hall.name))
		return
	var id: String = _hall.id
	App.cups.leave()
	if App.cups.enter(id):
		App.feedback.reward()
		App.router.go(App.BRACKET)


# ---------- the ceremony ----------

## The champion's moment: the throne rises out of the floor into the light,
## the rays bloom, the title pops, sparkles and confetti fall.
func _celebrate(stage: Control, heading: Control) -> void:
	App.feedback.win()
	var confetti := Confetti.new(size.x)
	add_child(confetti)
	confetti.position = Vector2(size.x / 2.0, -20)
	if App.preferences.get_flag("reduced_motion"):
		return
	await get_tree().process_frame
	var throne: Control = stage.get_node("Throne")
	var rays: Control = stage.get_node("Rays")
	throne.position.y = 140.0
	throne.modulate.a = 0.0
	rays.modulate.a = 0.0
	heading.pivot_offset = heading.size / 2.0
	heading.scale = Vector2(0.6, 0.6)
	var tween := create_tween()
	tween.tween_property(throne, "position:y", 0.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(throne, "modulate:a", 1.0, 0.5)
	tween.tween_property(rays, "modulate:a", 1.0, 0.5)
	tween.parallel().tween_property(heading, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func() -> void:
		var at := stage.global_position - global_position + stage.size / 2.0
		Sparkle.burst(self, at, Palette.GOLD, 36, 160)
		Sparkle.burst(self, at, _accent, 24, 110)
	)
