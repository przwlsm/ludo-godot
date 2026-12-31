class_name Splash
extends Control
## The first breath. The spinner of the app icon, which the phone and then the
## engine show at rest while they start, wakes up: it spins, slows down, the name
## appears, and it glides into its well as the case comes up round it. A tap
## skips ahead.

signal finished

const STILL := 0.22  # the engine's picture gives way to the live toy
const WAKE := 0.3
const SLOW := 1.8
const GLIDE := 0.6
const MELT := 0.28
const COMPILE := 0.12  # the home page is drawn this long, unseen, to be ready later
const FAST := 46.0

var _home: HomeScreen
var _card: ToyCard
var _toy: SpinnerToy
var _view := SpinnerView.new()
var _window := Control.new()  # the part of the screen the view may paint
var _name := Label.new()
var _picture := ColorRect.new()  # what the engine showed until now
var _time := 0.0
var _started := false


func _init(home: HomeScreen) -> void:
	_home = home
	_card = home.card_of("spinner")
	_toy = _card.toy as SpinnerToy


func _ready() -> void:
	theme = ToyTheme.build()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view.as_card(0.0)
	_view.wear(App.material_part("spinner", App.settings.material_of("spinner"), "look"))
	_window.clip_contents = true
	_window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_window)
	_window.add_child(_view)
	_name.text = App.NAME
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 40)
	_name.modulate.a = 0.0
	add_child(_name)
	_picture.color = ProjectSettings.get_setting("application/boot_splash/bg_color")
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var drawn := TextureRect.new()
	drawn.texture = load(LaunchPicture.PATH)
	drawn.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	drawn.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	drawn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.add_child(drawn)
	drawn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_toy.state.angle = 0.0
	_toy.state.spin = 0.0
	_show(0.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		_time = maxf(_time, SLOW)


func _process(delta: float) -> void:
	# The first frames after start are long: don't let them eat the picture.
	_time += minf(delta, 1.0 / 30.0)
	_toy.state.spin = spin_at(_time)
	if _time < STILL:
		_toy.state.angle = 0.0
	_show(delta)
	App.sound.follow(_toy.state.spin if _time < SLOW else 0.0, 1.0, 0.0, 0.35)
	if _time >= SLOW and not _started:
		_started = true
		App.haptics.bump(0.1)
	if _time >= SLOW + GLIDE + MELT:
		App.sound.follow(0.0, 1.0, 0.0, 0.0)
		_home.show()
		finished.emit()
		queue_free()


## Awake softly, then slower and slower.
static func spin_at(time: float) -> float:
	var awake := smoothstep(STILL, STILL + WAKE, time)
	var left := 1.0 - clampf((time - STILL) / (SLOW - STILL), 0.0, 1.0)
	return awake * (SpinnerToy.IDLE_SPIN + (FAST - SpinnerToy.IDLE_SPIN) * left * left)


func _show(delta: float) -> void:
	var safe := DeviceScreen.safe_part(get_window())
	var middle := ToyLayout.on(safe, _toy.reach())
	middle.scale *= 0.62
	middle.centre.y -= safe.size.y * 0.04
	middle = ToyLayout.between(LaunchPicture.layout(size), middle, smoothstep(STILL, STILL + 0.9, _time))
	var share := ease(clampf((_time - SLOW) / GLIDE, 0.0, 1.0), -2.4)
	var now := ToyLayout.between(middle, _card.layout_on_screen(), share)
	# Two full pictures at once are too much for a small phone, and it would stay
	# slow afterwards. So the home page waits, and then only one well is painted twice.
	var landed := _time >= SLOW + GLIDE
	if landed and not _home.visible:
		_home.come_up_round("spinner", MELT)
	_home.visible = landed or _time < COMPILE
	var seen := Rect2(_card.global_position, Vector2.ONE * _card.size.x) if landed else Rect2(Vector2.ZERO, size)
	_window.position = seen.position
	_window.size = seen.size
	_view.position = -seen.position
	_view.size = size
	_view.place(now.centre, now.scale, get_window().content_scale_factor)
	_view.show_toy(_toy, delta)
	# The case comes up only once the spinner lies exactly in its well.
	_view.modulate.a = 1.0 - smoothstep(SLOW + GLIDE, SLOW + GLIDE + MELT, _time)
	_picture.modulate.a = 1.0 - smoothstep(0.0, STILL, _time)
	_name.position = Vector2(0.0, middle.centre.y + _toy.reach().y * middle.scale + 36.0)
	_name.size = Vector2(size.x, 56.0)
	_name.modulate.a = smoothstep(0.8, 1.3, _time) * (1.0 - smoothstep(0.0, 0.35, share))
