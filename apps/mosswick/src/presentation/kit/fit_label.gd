class_name FitLabel
extends Label
## A heading (or small line) that always shows its whole text: it shrinks to fit the
## width it is given and, when that would get too small, wraps onto two lines.
## It never pushes its container wider than the screen.

## Below this share of its normal size a heading of several words wraps.
const WRAP_BELOW := 0.75
const SMALLEST := 20

var _full := 0
var _words := ""
var _face: Font


func _init(value: String, font_size: int, color := Palette.INK, weight := 700, display := true) -> void:
	_full = font_size
	_face = Fonts.display(weight) if display else Fonts.body(weight)
	_words = value
	text = value
	accessibility_name = value
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_theme_font_override("font", _face)
	add_theme_font_size_override("font_size", font_size)
	add_theme_color_override("font_color", color)
	add_theme_constant_override("line_spacing", -4)
	resized.connect(_fit)


## Shows other words, fitted again.
func say(value: String) -> void:
	_words = value
	text = value
	accessibility_name = value
	_fit()


func _fit() -> void:
	if size.x <= 1.0:
		return
	var room := size.x - 2.0
	var one_line := _size_for(_words, room)
	var lines := _words
	var fitted := one_line
	if one_line < _full * WRAP_BELOW and _words.contains(" "):
		var halves := _halves()
		lines = "\n".join(halves)
		fitted = mini(_size_for(halves[0], room), _size_for(halves[1], room))
		fitted = mini(fitted, roundi(_full * WRAP_BELOW))
	if text != lines:
		text = lines
	if get_theme_font_size("font_size") != fitted:
		add_theme_font_size_override("font_size", fitted)


## The biggest size, up to the normal one, at which `line` fits `room`.
func _size_for(line: String, room: float) -> int:
	var wide := _face.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, _full).x
	return clampi(floori(_full * minf(1.0, room / maxf(1.0, wide))), SMALLEST, _full)


## The text split at the space nearest its middle.
func _halves() -> PackedStringArray:
	var best := -1
	for i in _words.length():
		if _words[i] == " " and (best < 0 or absi(i * 2 - _words.length()) < absi(best * 2 - _words.length())):
			best = i
	return PackedStringArray([_words.substr(0, best), _words.substr(best + 1)])
