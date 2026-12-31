class_name RestoreMoment
extends PanelContainer
## The big moment: a building's last moss is brushed off with a finger, then
## it wakes up (colour, light, a bounce, confetti) and shows its gift and
## perk. Everything was already paid when the puzzle was solved, so leaving
## early loses nothing. "Brush it for me" does it without swiping.

signal done

## Brushing this much is enough: the rest falls by itself.
const ENOUGH := 0.18
const BRUSH := 62.0

var _building: Building
var _art: BuildingArt
var _heading: Label
var _line: Label
var _meter: Meter
var _after: VBoxContainer
var _help: CandyButton
var _awake := false
var _last_point := Vector2.INF
var _last_sound := 0


func _init(building: Building) -> void:
	_building = building
	var glass := Card.glass(28)
	glass.bg_color = Palette.GLASS
	add_theme_stylebox_override("panel", glass)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	add_child(column)
	_heading = _centred("One last sweep!", Fonts.TITLE - 4, Palette.GOLD_TRIM, true)
	column.add_child(_heading)
	_line = _centred("Swipe the moss off %s" % building.name, Fonts.SMALL, Palette.NIGHT_SOFT, false)
	column.add_child(_line)
	_art = BuildingArt.new(building.id, 0, 0.0, 1.0, true)
	_art.custom_minimum_size = Vector2(0, 470)
	_art.mouse_filter = Control.MOUSE_FILTER_STOP
	_art.gui_input.connect(_on_brush)
	_art.brushed.connect(_on_brushed)
	column.add_child(_art)
	_meter = Meter.new(0.0, Palette.LEAF, Color(1, 1, 1, 0.1), 16)
	column.add_child(_meter)
	_help = CandyButton.new("Brush it for me", Tones.GLASS, "sprout", 76)
	_help.font_size = Fonts.SMALL
	_help.pressed.connect(_wake)
	column.add_child(_help)
	_after = VBoxContainer.new()
	_after.add_theme_constant_override("separation", 14)
	_after.hide()
	column.add_child(_after)


func _centred(text: String, font_size: int, colour: Color, display: bool) -> Label:
	var label := UiTheme.label(text, font_size, colour, display, 700)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _on_brush(event: InputEvent) -> void:
	if _awake:
		return
	var down: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	var drag: bool = event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	if not down and not drag:
		return
	var from := _last_point if drag and _last_point != Vector2.INF else Vector2(event.position)
	# Along the finger's path, so a fast swipe leaves no gaps.
	var steps := maxi(1, ceili(from.distance_to(event.position) / (BRUSH * 0.6)))
	for i in steps:
		_art.brush_at(from.lerp(event.position, float(i + 1) / steps), BRUSH)
	_last_point = event.position
	_art.accept_event()


func _on_brushed(_at: Vector2) -> void:
	var cleared := 1.0 - _art.moss()
	_meter.set_ratio(cleared)
	_art.life = cleared * 0.3
	var now := Time.get_ticks_msec()
	if now - _last_sound > 55:
		_last_sound = now
		UiFeedback.play("leaf", -5.0, 0.9 + cleared * 0.6)  # rises as it gets clean
	if _art.moss() <= ENOUGH:
		_wake()


func _wake() -> void:
	if _awake:
		return
	_awake = true
	_help.hide()
	_meter.set_ratio(1.0)
	await _art.shed_to(0.0)
	if not is_inside_tree():
		return
	UiFeedback.win()
	_heading.text = "Restored!"
	_line.text = _building.story
	if UiFeedback.reduced_motion():
		_art.life = 1.0
	else:
		Motion.pop(_heading, 1.25)
		var tween := create_tween()
		tween.tween_property(_art, "life", 1.0, 0.7).set_trans(Tween.TRANS_SINE)
		tween.parallel().tween_property(_art, "stretch", 0.9, 0.14).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(_art, "stretch", 1.0, 0.9).set_delay(0.14).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		var confetti := Confetti.new(_art.size.x)
		confetti.position = Vector2(_art.size.x / 2.0, -10)
		_art.add_child(confetti)
		for i in 4:
			Sparkle.burst(_art, _art.size * Vector2(0.2 + 0.2 * i, 0.35 + 0.2 * (i % 2)), Palette.GLOW, 18, 46.0)
		await tween.finished
		if not is_inside_tree():
			return
	_show_gifts()


func _show_gifts() -> void:
	_meter.hide()
	var list := PerkList.new()
	list.add_gift(_building, "Your gift")
	list.add_perk(_building)
	if App.restoration.is_complete():
		var whole := App.restoration.complete_gift
		list.add_row("star", "%s!" % whole.title, "Every building restored: +%d acorns and your title on friends' boards." % whole.acorns, Palette.HONEY)
	_after.add_child(list)
	var ok := CandyButton.new("Lovely", Tones.HONEY, "check", 96)
	ok.pressed.connect(func() -> void: done.emit())
	_after.add_child(ok)
	_after.show()
	UiFeedback.reward()
	if not UiFeedback.reduced_motion():
		Motion.rise_in(list.get_children() + [ok], 0.12)
		ok.attract()
