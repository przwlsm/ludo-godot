class_name TodayCard
extends Button
## The first place in the case: one small calm thing to do today, and a flower
## that opens when it is done.

var _well := ToyView.new(preload("res://src/presentation/draw/plain_table.gdshader"), preload("res://src/presentation/draw/plain_table_card.gdshader"), 0.1)
var _flower := DayFlower.new()
var _words := Label.new()
var _title := Label.new()
var _pressed := 0.0
var _done := false
var _time := 0.0


func _init() -> void:
	flat = true
	focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_well.as_card(ToyCard.CORNER)
	for part: Control in [_well, _flower, _words, _title]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	for label: Label in [_words, _title]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.text = "Today's moment"
	resized.connect(_arrange)


func show_day(moment: Moment, done: bool) -> void:
	_done = done
	_flower.colour = Color(GardenPlan.KINDS[moment.toy][1])
	_flower.open = 1.0 if done else 0.0
	_words.text = "Done for today" if done else moment.words
	_words.add_theme_color_override("font_color", ToyTheme.FAINT if done else ToyTheme.TEXT)
	accessibility_name = "Today's moment: %s" % _words.text


func live(seconds: float, dark: float) -> void:
	_time += seconds
	_well._paint.set_shader_parameter("dark", dark)
	# The bud breathes, so the eye finds it.
	_flower.modulate = Color(1, 1, 1, 1.0 if _done else 0.80 + 0.20 * sin(_time * 1.6))
	var goal := 1.0 if get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED] else 0.0
	if _pressed != goal:
		_pressed = move_toward(_pressed, goal, seconds * 8.0)
		pivot_offset = Vector2.ONE * size.x * 0.5
		scale = Vector2.ONE * (1.0 - 0.035 * _pressed)


func _arrange() -> void:
	var wide := size.x
	_well.size = Vector2.ONE * wide
	_well.place(_well.size * 0.5, wide * 5.0, get_window().content_scale_factor)
	_flower.size = Vector2.ONE * wide * 0.36
	_flower.position = Vector2(wide * 0.32, wide * 0.14)
	_words.add_theme_font_size_override("font_size", clampi(roundi(wide * 0.098), 14, 22))
	_words.position = Vector2(12.0, wide * 0.54)
	_words.size = Vector2(wide - 24.0, wide * 0.38)
	_title.position = Vector2(0.0, wide + 8.0)
	_title.size = Vector2(wide, ToyCard.LABEL - 12.0)
