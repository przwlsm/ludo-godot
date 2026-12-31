extends Control
## Root node: the warm cream page with drifting motes, the screen host inside
## the phone's safe area, the Android back button, and the problem popup
## (App.problem) shown above every screen.

## The widest a screen gets, in design px (the phone layout is 720 wide).
const MAX_WIDTH := 860.0

var _host: Control
var _problem: Sheet


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.build()
	var page := ColorRect.new()
	page.color = Palette.PAGE
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(page)
	var glow := TextureRect.new()
	glow.texture = _top_glow()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	var motes := AmbientMotes.new(get_viewport_rect().size)
	add_child(motes)
	get_viewport().size_changed.connect(func() -> void: motes.cover(get_viewport_rect().size))
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_host)
	get_viewport().size_changed.connect(_fit_safe_area)
	_fit_safe_area()
	App.router.attach(_host)
	App.problem.connect(_show_problem)
	if App.SCREENS.has(App.START):
		App.router.go(App.START)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _problem != null and is_instance_valid(_problem):
			_problem.dismiss()  # back closes the problem popup first
			return
		App.router.back()


## One popup at a time: a newer problem replaces the one showing.
func _show_problem(title: String, text: String) -> void:
	if _problem != null and is_instance_valid(_problem):
		_problem.queue_free()
	UiFeedback.play("oops", -8.0)
	var popup := ProblemPopup.new(title, text)
	_problem = Sheet.new(popup)
	popup.done.connect(_problem.dismiss)
	_problem.closed.connect(func() -> void: _problem = null)
	add_child(_problem)


## A soft warm light from the top of the page.
func _top_glow() -> Texture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([Color(Palette.PAGE_DEEP, 0.0), Color(Palette.PAGE_DEEP, 0.0), Color(Palette.PAGE_DEEP, 0.9)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 8
	texture.height = 256
	return texture


## Keeps screens inside the phone's safe area (notches, rounded corners),
## and on wide screens (tablets, unfolded foldables) caps them to a column of
## MAX_WIDTH, centred on the page, so cards and buttons keep phone proportions.
func _fit_safe_area() -> void:
	var view := get_viewport_rect().size
	var left := 0.0
	var right := 0.0
	var top := 0.0
	var bottom := 0.0
	var window := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if OS.has_feature("mobile") and window.x > 0.0 and safe.size.x > 0.0:
		var to_view := view / window
		top = clampf(safe.position.y, 0.0, window.y * 0.15) * to_view.y
		left = clampf(safe.position.x, 0.0, window.x * 0.15) * to_view.x
		right = clampf(window.x - safe.end.x, 0.0, window.x * 0.15) * to_view.x
		bottom = clampf(window.y - safe.end.y, 0.0, window.y * 0.15) * to_view.y
	var spare := view.x - left - right - MAX_WIDTH
	if spare > 0.0:
		left += spare / 2.0
		right += spare / 2.0
	_host.offset_top = top
	_host.offset_left = left
	_host.offset_right = -right
	_host.offset_bottom = -bottom
