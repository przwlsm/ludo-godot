class_name ChipGrid
extends GridContainer
## Choices laid out as tiles in a grid, exactly one picked: the pick turns
## yellow in an ink outline, standing on its hard shadow. On emerald screens
## (`dark`) the other tiles are glass; on cream they are white. Each tile shows
## a name and an optional hint under it.

signal changed(index: int)

## Room under each tile for the pick's hard shadow.
const SHADOW := 5.0

var index := 0
var _tiles: Array[Control] = []
var _press := -1


func _init(labels: Array, hints: Array = [], selected := 0, cols := 3, dark := true, height := 96.0) -> void:
	columns = cols
	add_theme_constant_override("h_separation", 12)
	add_theme_constant_override("v_separation", 12)
	index = selected
	for i in labels.size():
		var tile := Control.new()
		tile.custom_minimum_size = Vector2(0, height)
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tile.mouse_filter = Control.MOUSE_FILTER_PASS
		var hint: String = str(hints[i]) if i < hints.size() else ""
		tile.draw.connect(_paint.bind(tile, i, str(labels[i]), hint, dark))
		tile.gui_input.connect(_on_input.bind(tile, i))
		add_child(tile)
		_tiles.append(tile)


func select(value: int) -> void:
	if value == index:
		return
	index = value
	UiFeedback.tap()
	for tile in _tiles:
		tile.queue_redraw()
	Motion.pop(_tiles[value], 1.06)
	changed.emit(value)


func _on_input(event: InputEvent, tile: Control, i: int) -> void:
	var tap := event as InputEventMouseButton
	if tap == null or tap.button_index != MOUSE_BUTTON_LEFT:
		return
	if tap.pressed:
		_press = i
	elif _press == i and Rect2(Vector2.ZERO, tile.size).has_point(tap.position):
		select(i)


func _paint(tile: Control, i: int, label: String, hint: String, dark: bool) -> void:
	var on := i == index
	var rect := Rect2(Vector2.ZERO, tile.size - Vector2(0, SHADOW))
	var ink: Color
	var muted: Color
	if on:
		# The pick: amber enamel on its own darker lip, glowing softly.
		Smooth.glow(tile, rect, 20, Color(Palette.YELLOW, 0.35), 10)
		Smooth.rounded_rect(tile, Rect2(rect.position + Vector2(0, SHADOW), rect.size), 20, Color("#a85a06"))
		Smooth.rounded_rect(tile, rect, 20, Palette.YELLOW, 1.5, Color(1, 1, 1, 0.3))
		ink = Palette.INK
		muted = Color(Palette.INK, 0.7)
	elif dark:
		Smooth.rounded_rect(tile, rect, 20, Color(1, 1, 1, 0.05), 1.5, Palette.EMERALD_LINE)
		ink = Palette.EMERALD_TEXT
		muted = Palette.EMERALD_MUTED
	else:
		Smooth.rounded_rect(tile, rect, 20, Palette.SURFACE, 1.5, UiTheme.GLASS_EDGE)
		ink = Palette.TEXT
		muted = Palette.SUBTLE
	var center := rect.get_center() - Vector2(0, 11 if hint != "" else 0)
	ScreenKit.centered_text(tile, label.to_upper(), center, 19, ink, UiTheme.font(800))
	if hint != "":
		ScreenKit.centered_text(tile, hint, center + Vector2(0, 25), 15, muted, UiTheme.font(600))
