class_name Segmented
extends Control
## A row of choices where exactly one is picked, in the design's three looks:
##   "light" - a cream track with the pick on a raised white tab (Store tabs);
##   "chips" - separate tiles, the pick in gold (the Players 2 / 3 / 4 row);
##   "dark"  - an emerald track with the pick on a lighter green tab, each
##             option with an optional line under it (CLASSIC / All 4 home);
##   "underline" - words in a row over a hairline, the pick in brand green
##             with a bar under it, each with an optional red count badge.
## The highlight slides to the new pick.

signal changed(index: int)

var index := 0
var _labels: Array
var _hints: Array
var _style: String
var _slide := 0.0
var _press_index := -1
## Counts shown as red badges beside the labels ("underline" style); 0 hides one.
var badges: Array = []
## Where each underline label is drawn: [x, width].
var _spots: Array = []


func _init(labels: Array, selected := 0, style := "light", hints: Array = [], height := 76.0) -> void:
	_labels = labels
	_hints = hints
	_style = style
	index = selected
	_slide = selected
	custom_minimum_size = Vector2(0, height)
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)


func select(value: int) -> void:
	if value == index:
		return
	index = value
	App.feedback.tap()
	create_tween().tween_method(func(v: float) -> void:
		_slide = v
		queue_redraw()
	, _slide, float(value), 0.22).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	changed.emit(value)


func _gui_input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if tap == null or tap.button_index != MOUSE_BUTTON_LEFT:
		return
	var at := clampi(int(tap.position.x / (size.x / _labels.size())), 0, _labels.size() - 1)
	if _style == "underline":
		at = index
		for i in _spots.size():
			if tap.position.x >= _spots[i][0] - 10.0 and tap.position.x <= _spots[i][0] + _spots[i][1] + 10.0:
				at = i
	if tap.pressed:
		_press_index = at
	elif at == _press_index:
		select(at)


func _draw() -> void:
	if _style == "underline":
		_draw_underline()
		return
	var count := _labels.size()
	var gap := 12.0 if _style == "chips" else 0.0
	var inset := 6.0 if _style != "chips" else 0.0
	var width := (size.x - inset * 2.0 - gap * (count - 1)) / count
	var height := size.y - inset * 2.0
	if _style == "light":
		Smooth.rounded_rect(self, Rect2(Vector2.ZERO, size), 22, Palette.SURFACE_HIGH)
	elif _style == "dark":
		Smooth.rounded_rect(self, Rect2(Vector2.ZERO, size), 22, Color(0, 0, 0, 0.22), 1.5, Palette.EMERALD_LINE)
	if _style != "chips":
		var pick := Rect2(Vector2(inset + _slide * width, inset), Vector2(width, height))
		var fill := Color.WHITE if _style == "light" else Palette.EMERALD_CARD_HIGH
		Smooth.rounded_rect(self, Rect2(pick.position + Vector2(0, 2), pick.size), 18, Color(0, 0, 0, 0.08))
		Smooth.rounded_rect(self, pick, 18, fill, 1.5, Palette.EMERALD_LINE if _style == "dark" else Palette.BORDER)
	for i in count:
		var cell := Rect2(Vector2(inset + i * (width + gap), inset), Vector2(width, height))
		var on := i == index
		if _style == "chips":
			var fill := Palette.GOLD if on else Color(1, 1, 1, 0.05)
			Smooth.rounded_rect(self, Rect2(cell.position + Vector2(0, 3), cell.size), 18, Palette.GOLD_DEEP if on else Color(0, 0, 0, 0.18))
			Smooth.rounded_rect(self, cell, 18, fill, 1.5, Color(0, 0, 0, 0) if on else Palette.EMERALD_LINE)
		var ink: Color
		match _style:
			"light":
				ink = Palette.TEXT if on else Palette.SUBTLE
			"chips":
				ink = Palette.ON_GOLD if on else Palette.EMERALD_MUTED
			_:
				ink = Palette.EMERALD_TEXT if on else Palette.EMERALD_MUTED
		var hint: String = _hints[i] if i < _hints.size() else ""
		var center := cell.get_center() - Vector2(0, 9 if hint != "" else 0)
		var text: String = str(_labels[i])
		var font := UiTheme.font(800) if _style != "chips" else UiTheme.display_font()
		var font_size := 30 if _style == "chips" else 19
		ScreenKit.centered_text(self, text.to_upper() if _style != "chips" else text, center, font_size, ink, font)
		if hint != "":
			ScreenKit.centered_text(self, hint, center + Vector2(0, 22), 15, Color(ink, 0.7), UiTheme.font(500))


func _draw_underline() -> void:
	var font := UiTheme.caps_font()
	var x := 0.0
	var spots: Array = []
	for i in _labels.size():
		var text: String = str(_labels[i]).to_upper()
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		var badge: int = badges[i] if i < badges.size() else 0
		var total := width + (34.0 if badge > 0 else 0.0)
		spots.append([x, total])
		var on := i == index
		draw_string(font, Vector2(x, size.y * 0.55), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Palette.BRAND if on and not Palette.is_night() else (Palette.GOLD if on else Palette.SUBTLE))
		if badge > 0:
			var c := Vector2(x + width + 18, size.y * 0.55 - 6)
			Smooth.rounded_rect(self, Rect2(c - Vector2(13, 11), Vector2(26, 22)), 11, Palette.DANGER)
			ScreenKit.centered_text(self, str(badge), c, 14, Color.WHITE, UiTheme.font(800))
		x += total + 34.0
	_spots = spots
	draw_rect(Rect2(0, size.y - 1.5, size.x, 1.5), Palette.BORDER)
	# The bar slides between the picks.
	var a: Array = spots[int(floor(_slide))]
	var b: Array = spots[mini(int(ceil(_slide)), spots.size() - 1)]
	var t: float = _slide - floor(_slide)
	Smooth.rounded_rect(self, Rect2(Vector2(lerpf(a[0], b[0], t), size.y - 4), Vector2(lerpf(a[1], b[1], t), 4)), 2, Palette.BRAND if not Palette.is_night() else Palette.GOLD)
