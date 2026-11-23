extends Control
## Root node: the warm cream page with drifting motes, the screen host inside
## the phone's safe area, and the Android back button.

var _host: Control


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
	add_child(AmbientMotes.new(get_viewport_rect().size))
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_host)
	get_viewport().size_changed.connect(_fit_safe_area)
	_fit_safe_area()
	App.router.attach(_host)
	if App.SCREENS.has(App.START):
		App.router.go(App.START)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		App.router.back()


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


## Keeps screens clear of the notch and the navigation bar.
func _fit_safe_area() -> void:
	if not OS.has_feature("mobile"):
		return
	var window := Vector2(DisplayServer.window_get_size())
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if window.x <= 0.0 or safe.size.x <= 0.0:
		return
	var to_view := get_viewport_rect().size / window
	_host.offset_top = clampf(safe.position.y, 0.0, window.y * 0.15) * to_view.y
	_host.offset_left = clampf(safe.position.x, 0.0, window.x * 0.15) * to_view.x
	_host.offset_right = -clampf(window.x - safe.end.x, 0.0, window.x * 0.15) * to_view.x
	_host.offset_bottom = -clampf(window.y - safe.end.y, 0.0, window.y * 0.15) * to_view.y
