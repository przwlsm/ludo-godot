class_name HallCard
extends PanelContainer
## One hall of the Royal Road as its own card, in its own colours: its name
## and line, its throne turning on a lit stage, its values
## (entry, prize, gems, runner-up), the knockout path and the way in.
## The throne is only built while the card is in view or next to it
## (set_showing), so a row of eight costs no more than two.

## The throne: not built, built but held still, or turning.
enum Showing { NONE, STILL, LIVE }

const STAGE_HEIGHT := 420.0

var hall: Dictionary
var _style: Dictionary
var _accent: Color
var _stage: Control
var _showcase: Showcase3D
var _decor: Control
var _time := 0.0


## `state` is "won", "open" or "locked"; `busy` when this hall's cup is under
## way; `other_busy` when another hall's cup is. Any hall can be entered at
## any time, coins permitting. `on_action` runs when the button is pressed.
func _init(p_hall: Dictionary, state: String, busy: bool, other_busy: bool, on_action: Callable) -> void:
	hall = p_hall
	_style = ThroneStyles.of(hall.id)
	_accent = Color(_style.accent)
	mouse_filter = Control.MOUSE_FILTER_PASS
	# Its glow and stars stay on the card, off its neighbours.
	clip_contents = true
	var box := StyleBoxEmpty.new()
	add_theme_stylebox_override("panel", box)
	var background := ScreenKit.gradient_rect(Color(_style.top), Color(_style.bottom), 34.0, 0.12)
	add_child(background)
	_decor = Control.new()
	_decor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_decor.draw.connect(_draw_decor.bind(state))
	add_child(_decor)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 26)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caption := Kit.caps("Royal Road cup · 4 players", _accent, 14)
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(caption)
	top.add_child(_status_tag(state, busy))
	column.add_child(top)
	column.add_child(Kit.title(hall.name, 52, Color.WHITE))
	column.add_child(Kit.body(_style.tagline, 20, Color(1, 1, 1, 0.72)))
	_stage = Control.new()
	_stage.custom_minimum_size = Vector2(0, STAGE_HEIGHT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_stage)
	column.add_child(_values())
	column.add_child(_stepper(state, busy))
	column.add_child(_button(state, busy, other_busy, on_action))


func _process(delta: float) -> void:
	_time += delta
	_decor.queue_redraw()


## Builds, holds or drops the throne; only the card in view turns (and
## twinkles).
func set_showing(showing: Showing) -> void:
	if showing == Showing.NONE:
		if _showcase != null:
			_showcase.queue_free()
			_showcase = null
		set_process(false)
		return
	if _showcase == null:
		_showcase = Showcase3D.new(ThroneModel.build(hall.id), 11.3, 2.15)
		_showcase.rim_color = _accent
		# Swipes belong to the pager, so the throne itself takes no touches.
		_showcase.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_showcase.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_stage.add_child(_showcase)
	var live := showing == Showing.LIVE
	_showcase.set_live(live)
	set_process(live and not App.preferences.get_flag("reduced_motion"))


# ---------- parts ----------

func _status_tag(state: String, busy: bool) -> Control:
	if busy:
		return ScreenKit.tag("IN PROGRESS", _accent, Color(_style.bottom), 13)
	if state == "won":
		return ScreenKit.tag("CLAIMED ×%d" % App.profiles.profile.thrones[hall.id], Palette.GOLD, Palette.ON_GOLD, 13)
	if state == "locked":
		return ScreenKit.tag("NEED COINS", Color(0, 0, 0, 0.3), Color(1, 1, 1, 0.75), 13)
	return ScreenKit.tag("OPEN", Color(1, 1, 1, 0.14), Color.WHITE, 13)


## Entry, prize, gems and runner-up, each on a glass tile.
func _values() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var entry := "Free" if hall.entry == 0 else WalletPill.short(hall.entry)
	for spec in [["Entry", "coin", entry], ["Prize", "coin", WalletPill.short(hall.prize)], ["Gems", "gem", str(hall.gems)], ["Runner-up", "coin", WalletPill.short(hall.runner_up)]]:
		var tile := PanelContainer.new()
		var box := UiTheme.card(Color(1, 1, 1, 0.08), 20, 0, Color(1, 1, 1, 0.14))
		box.set_border_width_all(1)
		box.content_margin_top = 10
		box.content_margin_bottom = 10
		box.content_margin_left = 6
		box.content_margin_right = 6
		tile.add_theme_stylebox_override("panel", box)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var stack := VBoxContainer.new()
		stack.add_theme_constant_override("separation", 4)
		stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(stack)
		var label := Kit.caps(spec[0], Color(1, 1, 1, 0.6), 11)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		stack.add_child(label)
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override("separation", 5)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if spec[2] != "Free":
			line.add_child(Icon.new(spec[1], 22))
		line.add_child(Kit.title(spec[2], 26, Palette.GOLD if spec[0] == "Prize" else Color.WHITE))
		stack.add_child(line)
		row.add_child(tile)
	return row


## The knockout as three steps: Semifinal, Final, Throne; done ones lit, the
## one you are on glowing.
func _stepper(state: String, busy: bool) -> Control:
	var done := 0
	if busy:
		done = 1 if App.cups.bracket.stage() == CupBracket.FINAL else 0
	elif state == "won":
		done = 3
	var current := done if busy else -1
	var steps := Control.new()
	steps.custom_minimum_size = Vector2(0, 60)
	steps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var labels := ["Semifinal", "Final", "Throne"]
	var accent := _accent
	steps.draw.connect(func() -> void:
		var w := steps.size.x
		var xs := [22.0, w / 2.0, w - 22.0]
		for i in 2:
			steps.draw_line(Vector2(xs[i] + 18, 18), Vector2(xs[i + 1] - 18, 18), Palette.GOLD if i < done else Color(1, 1, 1, 0.16), 4.0, true)
		for i in 3:
			var c := Vector2(xs[i], 18)
			if i == current:
				Smooth.circle(steps, c, 19, Color(accent, 0.35))
			if i < done:
				Smooth.circle(steps, c, 14, Palette.GOLD)
				Icon.paint(steps, "check" if i < 2 else "crown", Rect2(c - Vector2(9, 9), Vector2(18, 18)), Palette.ON_GOLD)
			else:
				Smooth.circle(steps, c, 14, Color(0, 0, 0, 0.3))
				Smooth.ring(steps, c, 13, 2.5, accent if i == current else Color(1, 1, 1, 0.3))
				if i == 2:
					Icon.paint(steps, "crown", Rect2(c - Vector2(8, 8), Vector2(16, 16)), Color(1, 1, 1, 0.45))
			var font := UiTheme.caps_font()
			var text: String = labels[i].to_upper()
			var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
			var x := clampf(c.x - width / 2.0, 0.0, w - width)
			steps.draw_string(font, Vector2(x, 54), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Palette.GOLD if i < done else (accent if i == current else Color(1, 1, 1, 0.5)))
	)
	return steps


func _button(state: String, busy: bool, other_busy: bool, on_action: Callable) -> Control:
	var button: CtaButton
	if busy:
		button = CtaButton.new("Continue cup", "primary", true, 86)
	elif other_busy:
		return _closed("trophy", "Finish your cup first")
	elif state == "locked":
		return _closed("lock", "Need %s coins to enter" % WalletPill.short(hall.entry))
	else:
		var entry := "Free" if hall.entry == 0 else WalletPill.short(hall.entry) + " c"
		button = CtaButton.new(("Play again · %s" if state == "won" else "Enter · %s") % entry, "primary", true, 86)
	button.pressed.connect(on_action)
	return button


## In place of the button while the hall can't be entered: a dark glass bar
## with the reason.
func _closed(glyph: String, text: String) -> Control:
	var bar := PanelContainer.new()
	var box := UiTheme.card(Color(0, 0, 0, 0.28), 26, 0, Color(1, 1, 1, 0.14))
	box.set_border_width_all(1)
	bar.add_theme_stylebox_override("panel", box)
	bar.custom_minimum_size = Vector2(0, 86)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_theme_constant_override("separation", 12)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(line)
	line.add_child(Icon.new(glyph, 26, Color(1, 1, 1, 0.75)))
	line.add_child(Kit.title(text.to_upper(), 22, Color(1, 1, 1, 0.8)))
	return bar


# ---------- the backdrop ----------

## The stage light: a glow and beam in the hall's accent behind the throne,
## rings, twinkling stars, a floor
## shadow and the card's edge (gold once won).
func _draw_decor(state: String) -> void:
	var d := _decor
	var w := d.size.x
	var stage := Rect2(_stage.global_position - global_position, _stage.size)
	var c := stage.get_center() + Vector2(0, 10)
	var beam := PackedVector2Array([Vector2(c.x - 50, 0), Vector2(c.x + 50, 0), Vector2(c.x + 230, stage.end.y), Vector2(c.x - 230, stage.end.y)])
	Smooth.polygon(d, beam, Color(_accent, 0.06))
	Textures.draw_at(d, Textures.soft(), c, w * 0.52, Color(_accent, 0.3))
	for i in 3:
		Smooth.ring(d, c, 110.0 + i * 62.0, 1.5, Color(1, 1, 1, 0.06 - i * 0.012))
	Textures.draw_at(d, Textures.soft(), Vector2(c.x, stage.end.y - 34), Vector2(230, 36), Color(0, 0, 0, 0.4))
	var seed_value := Cups.HALLS.find(hall) * 7 + 3
	for i in 16:
		var at := Vector2(fposmod(sin(seed_value + i * 12.9898) * 43758.5453, 1.0) * w, 20.0 + fposmod(sin(seed_value + i * 78.233) * 12543.21, 1.0) * (stage.end.y - 10.0))
		var glint := 0.5 + 0.5 * sin(_time * (1.2 + (i % 4) * 0.35) + i * 1.7)
		var r := 3.0 + (i % 3) * 2.0
		Smooth.polygon(d, Smooth.star(at, r * (0.7 + glint * 0.5), 0.35), Color(_accent.lightened(0.4), 0.15 + glint * 0.5))
	var edge := StyleBoxFlat.new()
	edge.draw_center = false
	edge.set_corner_radius_all(34)
	edge.corner_detail = 12
	edge.anti_aliasing = true
	edge.set_border_width_all(3 if state == "won" else 2)
	edge.border_color = Palette.GOLD if state == "won" else Color(_accent, 0.35)
	d.draw_style_box(edge, Rect2(Vector2.ZERO, d.size))
