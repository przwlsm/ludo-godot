class_name BottomCard
extends Control
## A card over the toy with a list inside. It scrolls when the screen is short,
## never gets wider than is comfortable, and closes with a tap outside.

signal closed

const WIDEST := 420.0
const GAP := 14.0

var rows := VBoxContainer.new()

var _card := PanelContainer.new()
var _scroll := ScrollContainer.new()
var _safe := Rect2()


func _init(title: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gui_input.connect(_tapped_outside)
	rows.add_theme_constant_override("separation", 10)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_child(rows)
	_card.add_child(_scroll)
	add_child(_card)
	add_text(title, 20)
	rows.minimum_size_changed.connect(_fit, CONNECT_DEFERRED)


func fit(safe: Rect2) -> void:
	_safe = safe
	_fit()


func add_text(text: String, font_size := 16, colour := ToyTheme.TEXT) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", colour)
	rows.add_child(label)
	return label


## A named slider; `change` gets every new value.
func add_slider(text: String, value: float, least: float, most: float, change: Callable, show_number := false) -> HSlider:
	var label := add_text(text, 15, ToyTheme.FAINT)
	var slider := HSlider.new()
	slider.min_value = least
	slider.max_value = most
	slider.step = (most - least) / 200.0
	slider.value = value
	slider.custom_minimum_size.y = 40
	slider.focus_mode = Control.FOCUS_NONE
	slider.accessibility_name = text
	if show_number:
		label.text = "%s  %s" % [text, String.num(value, 3)]
	slider.value_changed.connect(func(to: float) -> void:
		if show_number:
			label.text = "%s  %s" % [text, String.num(to, 3)]
		change.call(to))
	rows.add_child(slider)
	return slider


func add_button(text: String, press: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 48
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(press)
	rows.add_child(button)
	return button


func _fit() -> void:
	if _safe.size.x <= 0.0:
		return
	var wide := minf(WIDEST, _safe.size.x - 2.0 * GAP)
	var inside := 40.0  # the card's own margins
	_scroll.custom_minimum_size = Vector2(wide - inside, minf(rows.get_combined_minimum_size().y, _safe.size.y - 2.0 * GAP - inside))
	_card.size = Vector2.ZERO
	_card.reset_size()
	_card.position = Vector2(_safe.get_center().x - wide * 0.5, _safe.end.y - GAP - _card.size.y)


func _tapped_outside(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		closed.emit()
