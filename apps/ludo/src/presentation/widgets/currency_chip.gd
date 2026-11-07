class_name CurrencyChip
extends PanelContainer
## A pill with a thin amber outline showing coins or gems, with a small "+".
## Tapping it calls `on_tap` (the screen decides where it leads). Changes
## count up smoothly.

var _label: Label
var _shown := 0.0
var _tween: Tween


func _init(icon_kind: String, value: int, on_tap := Callable()) -> void:
	var box := UiTheme.card(Palette.SURFACE_LOW, UiTheme.PILL, 0, Color(Palette.GOLD, 0.55), 0)
	box.content_margin_left = 8
	box.content_margin_right = 8
	box.content_margin_top = 4
	box.content_margin_bottom = 4
	add_theme_stylebox_override("panel", box)
	var row := Kit.hbox(8)
	add_child(row)
	row.add_child(Icon.new(icon_kind, 34))
	_label = UiTheme.label("", UiTheme.LABEL, Palette.TEXT, 700)
	row.add_child(_label)
	var plus := Control.new()
	plus.custom_minimum_size = Vector2(30, 30)
	plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tint := Palette.GOLD if icon_kind == "coin" else Palette.BLUE
	plus.draw.connect(func() -> void:
		Smooth.circle(plus, plus.size / 2.0, 14, tint)
		Icon.paint(plus, "plus", Rect2(plus.size / 2.0 - Vector2(9, 9), Vector2(18, 18)), Palette.ON_GOLD if icon_kind == "coin" else Palette.ON_COLOR)
	)
	row.add_child(plus)
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(func(event: InputEvent) -> void:
		var tap := event as InputEventMouseButton
		if tap != null and not tap.pressed and tap.button_index == MOUSE_BUTTON_LEFT:
			UiFeedback.tap()
			if on_tap.is_valid():
				on_tap.call()
	)
	_shown = value
	_label.text = format(value)


func set_value(value: int) -> void:
	if int(_shown) == value:
		return
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(v: float) -> void:
		_shown = v
		_label.text = format(int(v))
	, _shown, float(value), 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Motion.pop(self, 1.1)


static func format(value: int) -> String:
	if value >= 1000000:
		return "%.1fM" % (value / 1000000.0)
	if value >= 10000:
		var thousands := "%.1f" % (value / 1000.0)
		return thousands.trim_suffix(".0") + "K"
	var text := str(value)
	if value >= 1000:
		text = text.left(text.length() - 3) + "," + text.right(3)
	return text
