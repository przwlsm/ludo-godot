class_name Pager
extends Control
## Pages side by side, one in view at a time, with the neighbours peeking in
## at the edges. Swipe sideways (or call show_page) to move between them; a
## flick is enough. Vertical drags pass through to the scroller around it.

signal page_changed(index: int)

## How much of each neighbour shows, and the gap between pages.
const PEEK := 14.0
const GAP := 12.0
## A finger must move this far sideways (more than down) to start a swipe.
const SWIPE := 16.0

var current := 0
var _pages: Array[Control] = []
## Where the strip stands, in pages (1.5 is halfway between page 1 and 2).
var _offset := 0.0
var _press := Vector2.ZERO
var _from := 0.0
var _flick := 0.0
var _tracking := false
var _dragging := false
var _tween: Tween


func _init() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_PASS
	resized.connect(_layout)


func add_page(page: Control) -> void:
	_pages.append(page)
	add_child(page)
	page.minimum_size_changed.connect(_layout)
	_layout()


func page_count() -> int:
	return _pages.size()


func show_page(index: int, animate := true) -> void:
	index = clampi(index, 0, _pages.size() - 1)
	var changed := index != current
	current = index
	if _tween != null:
		_tween.kill()
	if animate and not App.preferences.get_flag("reduced_motion"):
		_tween = create_tween()
		_tween.tween_method(_set_offset, _offset, float(index), 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	else:
		_set_offset(float(index))
	if changed:
		page_changed.emit(index)


func _page_width() -> float:
	return maxf(1.0, size.x - 2.0 * (PEEK + GAP))


func _set_offset(value: float) -> void:
	_offset = value
	_layout()


func _layout() -> void:
	var height := 0.0
	for page in _pages:
		height = maxf(height, page.get_combined_minimum_size().y)
	if custom_minimum_size.y != height:
		custom_minimum_size.y = height
	var width := _page_width()
	for i in _pages.size():
		var page := _pages[i]
		page.position = Vector2(PEEK + GAP + (i - _offset) * (width + GAP), 0)
		page.size = Vector2(width, height)
		# Pages far out of view are hidden, so they cost nothing to draw.
		page.visible = absf(i - _offset) < 1.5


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_press = button.position
			_tracking = true
			_dragging = false
		else:
			if _dragging:
				_settle()
			_tracking = false
			_dragging = false
		return
	var motion := event as InputEventMouseMotion
	if motion == null or not _tracking:
		return
	var moved := motion.position - _press
	if not _dragging:
		if absf(moved.x) < SWIPE or absf(moved.x) < absf(moved.y):
			return
		_dragging = true
		_from = _offset
		_press = motion.position
		moved = Vector2.ZERO
		if _tween != null:
			_tween.kill()
	var offset := _from - moved.x / (_page_width() + GAP)
	# Past the first or last page the strip gives, like a rubber band.
	var last := float(_pages.size() - 1)
	if offset < 0.0:
		offset *= 0.3
	elif offset > last:
		offset = last + (offset - last) * 0.3
	_flick = motion.relative.x
	_set_offset(offset)
	accept_event()


## Lets go of a swipe: on to the next page if it went far enough or was
## flicked, else back.
func _settle() -> void:
	var travel := _offset - current
	var target := current
	if travel > 0.18 or _flick < -10.0:
		target = current + 1
	elif travel < -0.18 or _flick > 10.0:
		target = current - 1
	show_page(target)
