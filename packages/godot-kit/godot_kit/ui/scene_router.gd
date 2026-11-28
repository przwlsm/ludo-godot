class_name SceneRouter
extends RefCounted
## Shows one screen at a time inside a host Control, with a soft cross-fade and
## a slight rise. Screens are registered by name, so adding a screen never
## changes this class. A screen is a Control script; if it has setup(params),
## it gets the params first; if it has go_back(), the back button calls it.

## A new screen is showing (its name), e.g. for the music to follow.
signal screen_changed(screen_name: String)

var _screens: Dictionary  # name -> script path
var _host: Control
var _current: Control
var _current_name := ""
var _current_params := {}


func _init(screens: Dictionary) -> void:
	_screens = screens


func attach(host: Control) -> void:
	_host = host


func go(screen_name: String, params: Dictionary = {}) -> void:
	assert(_host != null, "SceneRouter.attach() must be called before go()")
	assert(_screens.has(screen_name), "Unknown screen: %s" % screen_name)
	_current_name = screen_name
	_current_params = params
	var screen: Control = load(_screens[screen_name]).new()
	if screen.has_method("setup"):
		screen.setup(params)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	if _current != null:
		var leaving := _current
		leaving.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var out := leaving.create_tween()
		out.tween_property(leaving, "modulate:a", 0.0, 0.14)
		out.tween_callback(leaving.queue_free)
	_current = screen
	screen.modulate.a = 0.0
	_host.add_child(screen)
	var tween := screen.create_tween().set_parallel(true)
	tween.tween_property(screen, "modulate:a", 1.0, 0.24).set_delay(0.06)
	screen_changed.emit(screen_name)


func current_name() -> String:
	return _current_name


## The screen on show (never one still fading out), or null.
func current() -> Control:
	return _current


## Builds the current screen again, e.g. after the colour scheme changes.
func reload() -> void:
	if _current_name != "":
		go(_current_name, _current_params)


## The Android back button: the screen decides, or the app closes from a screen
## without go_back().
func back() -> void:
	if _current != null and _current.has_method("go_back"):
		_current.go_back()
	else:
		_host.get_tree().quit()
