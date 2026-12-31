class_name BeforeAfter
extends Control
## Two pictures of the same thing in one frame, with a gold handle to drag
## between them: `before` on the left, `after` on the right. It sweeps across
## once on arrival to show what it does.

const INSET := 34.0

## Where the handle is, 0..1.
var split := 0.5:
	set(value):
		split = clampf(value, 0.0, 1.0)
		_place()

var _window: Control
var _before: Control
var _handle: Control
var _tags: Array[Control] = []
var _tween: Tween


func _init(before: Control, after: Control, before_text := "Before", after_text := "After") -> void:
	clip_contents = true
	custom_minimum_size = Vector2(0, 340)
	mouse_default_cursor_shape = Control.CURSOR_HSIZE
	focus_mode = Control.FOCUS_ACCESSIBILITY
	accessibility_name = "%s and %s pictures" % [before_text, after_text]
	after.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(after)
	_window = Control.new()
	_window.clip_contents = true
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_window)
	_before = before
	_window.add_child(before)
	for text: String in [before_text, after_text]:
		var tag := Chip.new(text, "", Color(Palette.GLASS, 0.85), Palette.NIGHT_INK, Fonts.TINY)
		tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(tag)
		_tags.append(tag)
	_handle = Control.new()
	_handle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_handle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_handle.draw.connect(_draw_handle)
	add_child(_handle)
	resized.connect(_place)


func _ready() -> void:
	_place()
	if UiFeedback.reduced_motion():
		return
	split = 1.0
	_tween = create_tween()
	_tween.tween_interval(0.45)
	_tween.tween_property(self, "split", 0.12, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(self, "split", 0.5, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _gui_input(event: InputEvent) -> void:
	var pressed: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed
	var dragged: bool = event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
	if not pressed and not dragged:
		return
	if _tween != null:
		_tween.kill()
	if pressed:
		UiFeedback.haptic("count")
	split = event.position.x / maxf(1.0, size.x)
	accept_event()


func _place() -> void:
	if _handle == null:
		return
	_window.size = Vector2(size.x * split, size.y)
	_before.size = size
	for i in 2:
		var tag := _tags[i]
		tag.size = tag.get_combined_minimum_size()
		tag.position = Vector2(14.0 if i == 0 else size.x - tag.size.x - 14.0, 14.0)
		var room := size.x * split if i == 0 else size.x * (1.0 - split)
		tag.modulate.a = clampf((room - tag.size.x - 10.0) / 30.0, 0.0, 1.0)
	_handle.queue_redraw()


func _draw_handle() -> void:
	PictureFrame.draw(_handle, size, 22.0, Palette.GLASS, Color(Palette.GOLD_TRIM, 0.35))
	var x := clampf(size.x * split, 3.0, size.x - 3.0)
	var c := Vector2(clampf(x, INSET, size.x - INSET), size.y * 0.55)
	_handle.draw_line(Vector2(x + 2, 0), Vector2(x + 2, size.y), Color(0, 0, 0, 0.25), 7.0)
	_handle.draw_line(Vector2(x, 0), Vector2(x, size.y), Color("#FFF3D2"), 5.0)
	Smooth.circle(_handle, c + Vector2(0, 4), 31, Color(0, 0, 0, 0.3))
	Smooth.circle(_handle, c, 31, Palette.GOLD_TRIM)
	Smooth.circle(_handle, c, 26, Color("#FFF8E6"))
	for side: float in [-1.0, 1.0]:
		Smooth.polygon(_handle, PackedVector2Array([c + Vector2(side * 17, 0), c + Vector2(side * 7, -9), c + Vector2(side * 7, 9)]), Palette.WOOD)
