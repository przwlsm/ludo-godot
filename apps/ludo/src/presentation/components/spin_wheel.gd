class_name SpinWheel
extends ColorRect
## The lucky wheel as a modal: a coloured segment per prize (LuckySpin.SLOTS),
## a gold pointer at the top, and a spin that slows down over a few seconds,
## ticking as each segment passes the pointer, then lands on the prize the
## rules picked. The hint says what this spin costs (the first each day is free).

signal closed

const COLORS := ["#ef4444", "#2563eb", "#16a34a", "#f5a400", "#8b5cf6", "#0ea5e9", "#db2777", "#e08600"]
const SPIN_SECONDS := 4.2

var _wheel: Control
var _angle := 0.0
var _last_tick := 0
var _button: PressButton
var _result: Label
var _spinning := false


func _init() -> void:
	color = Color(Palette.SCRIM, 0.0)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = Kit.OVERLAY_Z
	mouse_filter = Control.MOUSE_FILTER_STOP
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	var box := UiTheme.card(Palette.SURFACE, 32, 30)
	box.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", box)
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var column := Kit.vbox(14)
	panel.add_child(column)
	var title := UiTheme.label("Lucky Spin", UiTheme.TITLE, Palette.TEXT, 800)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(title)
	var hint := UiTheme.label(_cost_text(), UiTheme.CAPTION, Palette.SUBTLE)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(hint)
	_wheel = Control.new()
	_wheel.custom_minimum_size = Vector2(0, 520)
	_wheel.draw.connect(_draw_wheel)
	column.add_child(_wheel)
	_result = UiTheme.label(" ", UiTheme.TITLE, Palette.GOLD_TEXT, 800)
	_result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_result)
	_button = PressButton.new("SPIN", "primary", "dice", 96, UiTheme.TITLE)
	_button.pressed.connect(_on_button)
	column.add_child(_button)

	panel.scale = Vector2(0.85, 0.85)
	panel.resized.connect(func() -> void: panel.pivot_offset = panel.size / 2.0)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "color:a", Palette.SCRIM.a, 0.25)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_button() -> void:
	if _spinning:
		return
	if _result.text.strip_edges() != "":
		_close()
		return
	var slot := App.profiles.spin()
	if slot < 0:
		_result.text = "Come back tomorrow!" if App.profiles.spins_left() == 0 else "An extra spin costs %d gems" % LuckySpin.EXTRA_GEMS
		return
	_spinning = true
	_button.set_enabled(false)
	var segment := TAU / LuckySpin.SLOTS.size()
	# Land the slot's centre under the pointer, after five full turns.
	var landing := -(slot + 0.5) * segment + randf_range(-0.3, 0.3) * segment
	var target := _angle - fposmod(_angle, TAU) + TAU * 5.0 + fposmod(landing, TAU)
	var tween := create_tween()
	tween.tween_method(_turn, _angle, target, SPIN_SECONDS).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	await tween.finished
	_spinning = false
	var reward := LuckySpin.reward(slot)
	_result.text = "+%s %s" % [CurrencyChip.format(reward.amount), {"coins": "coins", "gems": "gems", "xp": "XP"}[reward.kind]]
	Motion.pop(_result, 1.3)
	App.feedback.reward()
	Sparkle.burst(self, _wheel.get_global_rect().get_center() - global_position, Palette.GOLD, 48, 80)
	_button.set_enabled(true)
	_button.set_label("Collect")


## What the next spin costs, for the hint under the title.
static func _cost_text() -> String:
	match App.profiles.next_spin_cost():
		LuckySpin.FREE:
			return "Today's first spin is free. Up to 1,000 coins or 15 gems!"
		LuckySpin.CLUB:
			return "Free for Club members · %d left today" % App.profiles.spins_left()
		LuckySpin.AD:
			return "Paid by your ad credit · %d left today" % App.profiles.spins_left()
		LuckySpin.GEMS:
			return "This spin costs %d gems · %d left today" % [LuckySpin.EXTRA_GEMS, App.profiles.spins_left()]
	return "That is all the spins for today"


func _turn(value: float) -> void:
	_angle = value
	var tick := int(floor(value / (TAU / LuckySpin.SLOTS.size())))
	if tick != _last_tick:
		_last_tick = tick
		App.feedback.play("tap", -6.0, 1.4)
		App.feedback.vibrate(6, 0.3)
	_wheel.queue_redraw()


func _close() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.2)
	tween.tween_callback(func() -> void:
		closed.emit()
		queue_free()
	)


func _draw_wheel() -> void:
	var c := _wheel.size / 2.0
	var radius := minf(c.x, c.y) - 16.0
	var count := LuckySpin.SLOTS.size()
	var segment := TAU / count
	Textures.draw_at(_wheel, Textures.soft(), c + Vector2(0, 14), radius * 1.15, Color(0, 0, 0, 0.35))
	Smooth.circle(_wheel, c, radius + 14, Palette.GOLD_DEEP)
	Smooth.circle(_wheel, c, radius + 8, Palette.GOLD)
	for i in count:
		var start := -PI / 2.0 + i * segment + _angle
		var points := PackedVector2Array([c])
		for k in 17:
			var a := start + segment * k / 16.0
			points.append(c + Vector2(cos(a), sin(a)) * radius)
		var tint := Color(COLORS[i])
		Smooth.polygon(_wheel, points, tint if i % 2 == 0 else tint.darkened(0.12))
		var mid := start + segment / 2.0
		var slot: Dictionary = LuckySpin.SLOTS[i]
		var at := c + Vector2(cos(mid), sin(mid)) * radius * 0.66
		_wheel.draw_set_transform(at, mid + PI / 2.0, Vector2.ONE)
		var kind: String = {"coins": "coin", "gems": "gem", "xp": "star"}[slot.kind]
		Icon.paint(_wheel, kind, Rect2(Vector2(-24, -56), Vector2(48, 48)))
		var text := CurrencyChip.format(slot.amount)
		var font := UiTheme.font(800)
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
		_wheel.draw_string(font, Vector2(-width / 2.0, 22), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
		_wheel.draw_set_transform(Vector2.ZERO)
	# The studs on the rim, one between each pair of segments.
	for i in count:
		var a := -PI / 2.0 + i * segment + _angle
		Smooth.circle(_wheel, c + Vector2(cos(a), sin(a)) * (radius + 4), 7, Color.WHITE)
	Smooth.circle(_wheel, c, radius * 0.18, Palette.GOLD_DEEP)
	Smooth.circle(_wheel, c, radius * 0.15, Palette.GOLD)
	Icon.paint(_wheel, "crown", Rect2(c - Vector2.ONE * radius * 0.1, Vector2.ONE * radius * 0.2), Palette.ON_GOLD)
	# The pointer at the top.
	var tip := Vector2(c.x, c.y - radius + 22)
	Smooth.polygon(_wheel, PackedVector2Array([tip, Vector2(c.x - 26, c.y - radius - 26), Vector2(c.x + 26, c.y - radius - 26)]), Palette.GOLD_DEEP)
	Smooth.polygon(_wheel, PackedVector2Array([tip + Vector2(0, -6), Vector2(c.x - 18, c.y - radius - 20), Vector2(c.x + 18, c.y - radius - 20)]), Color.WHITE)
