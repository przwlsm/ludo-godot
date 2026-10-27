extends Control
## Root node: paints the page (Day or Night), keeps screens clear
## of notches and the status bar, hosts whichever screen is showing, and routes
## the Android back button.

var _host: Control
var _page: TextureRect


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UiTheme.build()

	_page = TextureRect.new()
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page.stretch_mode = TextureRect.STRETCH_SCALE
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.texture = _page_gradient()
	add_child(_page)
	App.preferences.changed.connect(_follow_scheme)

	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_host)
	get_viewport().size_changed.connect(_fit_safe_area)
	_fit_safe_area()

	App.router.attach(_host)
	App.router.go(App.HOME if App.preferences.get_flag("onboarded") else App.WELCOME)


func _page_gradient() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Palette.PAGE_TOP)
	gradient.set_color(1, Palette.PAGE_BOTTOM)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0)
	texture.fill_to = Vector2(0.5, 1)
	return texture


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		App.router.back()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN and is_node_ready():
		# The phone may have switched between light and dark while away.
		_follow_scheme()


## Repaints everything when Day or Night changes. A match in progress keeps its
## colours until the player leaves it, so the game is never restarted.
func _follow_scheme() -> void:
	var wanted := App.scheme()
	if wanted == Palette.scheme:
		return
	Palette.use_scheme(wanted)
	theme = UiTheme.build()
	_page.texture = _page_gradient()
	if App.router.current_name() != App.GAME:
		App.router.reload()


## Insets the screens by the display's safe area (notch, status and nav bars).
func _fit_safe_area() -> void:
	var window := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if window.x <= 0.0 or safe.size.x <= 0.0 or not OS.has_feature("mobile"):
		return
	var to_view := get_viewport_rect().size / window
	# Some phones report a safe area larger than the window; an inset is never
	# negative, so the screens are never pushed off the glass.
	var inset_top := clampf(safe.position.y, 0.0, window.y * 0.15)
	var inset_left := clampf(safe.position.x, 0.0, window.x * 0.15)
	var inset_right := clampf(window.x - safe.end.x, 0.0, window.x * 0.15)
	var inset_bottom := clampf(window.y - safe.end.y, 0.0, window.y * 0.15)
	_host.offset_top = inset_top * to_view.y
	_host.offset_left = inset_left * to_view.x
	_host.offset_right = -inset_right * to_view.x
	_host.offset_bottom = -inset_bottom * to_view.y
