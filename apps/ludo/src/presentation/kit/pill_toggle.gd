class_name PillToggle
extends Control
## The design's pill switch: options side by side in a dark rounded track;
## the picked one is a gold pill with dark gold text, the rest muted. Used for
## the table formation and the computer's difficulty.

signal changed(index: int)

var index := 0
var _labels: Array
var _font_size: int
## Equal widths across the track, or each option sized to its text.
var _fill: bool


func _init(labels: Array, selected := 0, height := 66.0, font_size := UiTheme.LABEL_SM, fill := true) -> void:
	_labels = labels
	index = selected
	_font_size = font_size
	_fill = fill
	custom_minimum_size = Vector2(0 if fill else _natural_width(), height)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _natural_width() -> float:
	var total := 8.0
	for text in _labels:
		total += _text_width(str(text)) + 30.0
	return total


func _text_width(text: String) -> float:
	return UiTheme.display_font(800).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _font_size).x


func _cells() -> Array:
	var cells := []
	var inner := Rect2(Vector2(4, 4), size - Vector2(8, 8))
	var x := inner.position.x
	for i in _labels.size():
		var width := inner.size.x / _labels.size() if _fill else _text_width(str(_labels[i])) + 30.0
		cells.append(Rect2(Vector2(x, inner.position.y), Vector2(width, inner.size.y)))
		x += width
	return cells


func _draw() -> void:
	Smooth.rounded_rect(self, Rect2(Vector2.ZERO, size), size.y / 2.0, Color(Palette.LOWEST, 0.8))
	var cells := _cells()
	for i in cells.size():
		var cell: Rect2 = cells[i]
		var on := i == index
		if on:
			Smooth.rounded_rect(self, Rect2(cell.position + Vector2(0, 3), cell.size), cell.size.y / 2.0, Color(0, 0, 0, 0.35))
			Smooth.rounded_rect(self, cell, cell.size.y / 2.0, Palette.SECONDARY_C)
		ScreenKit.centered_text(self, str(_labels[i]), cell.get_center(), _font_size, Palette.ON_SECONDARY_C if on else Palette.ON_VARIANT, UiTheme.display_font(800))


func _gui_input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if tap == null or tap.pressed or tap.button_index != MOUSE_BUTTON_LEFT:
		return
	var cells := _cells()
	for i in cells.size():
		if (cells[i] as Rect2).grow(4).has_point(tap.position) and i != index:
			index = i
			UiFeedback.tap()
			queue_redraw()
			changed.emit(i)
