class_name ToyCard
extends Button
## One well of the case: a living toy, or the hollow of one to come.

signal chosen(card: ToyCard)

const CORNER := 26.0
const LABEL := 44.0
## On a fast screen the toys take turns: each moves at most this often, so a case
## full of them stays smooth.
const TURN := 1.0 / 65.0

var kind: ToyKind
var toy: Toy
var view: ToyView
## How long its toy has stood still (s).
var waited := 0.0

var _window := SubViewport.new()
var _picture := TextureRect.new()
var _title := Label.new()
var _pressed := 0.0


func _init(to_kind: ToyKind) -> void:
	kind = to_kind
	flat = true
	focus_mode = Control.FOCUS_NONE
	accessibility_name = kind.title if kind.ready else "%s, coming soon" % kind.title
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	disabled = not kind.ready
	if kind.ready:
		toy = kind.make_toy.call(MotionSensor.new(), ToySound.new(), ToyHaptics.new())
		var material_name := App.settings.material_of(kind.id)
		toy.dress(App.toy_data(kind.id), material_name)
		view = kind.make_view.call()
		view.wear(App.material_part(kind.id, material_name, "look"))
		pressed.connect(func() -> void: chosen.emit(self))
	else:
		view = EmptyPlace.new(kind.id)
	view.as_card(CORNER)
	_window.transparent_bg = true
	_window.disable_3d = true
	_window.size_2d_override_stretch = true
	_window.render_target_update_mode = SubViewport.UPDATE_ONCE
	_window.add_child(view)
	add_child(_window)
	_picture.texture = _window.get_texture()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paint := CanvasItemMaterial.new()
	paint.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_picture.material = paint
	add_child(_picture)
	_title.text = kind.title
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not kind.ready:
		_title.text += "  ·  soon"
		_title.add_theme_color_override("font_color", ToyTheme.FAINT.darkened(0.25))
		_title.add_theme_font_size_override("font_size", 14)
	add_child(_title)
	resized.connect(_arrange)


## Every other toy starts half a turn later, to share the work out evenly.
func wait_half_a_turn() -> void:
	waited = TURN * 0.5


## Height for a width: the well is square, the name is under it.
static func tall_for(wide: float) -> float:
	return wide + LABEL


## Where the toy is on the screen now.
func layout_on_screen() -> ToyLayout:
	return ToyLayout.in_well(Rect2(global_position, Vector2.ONE * size.x), toy.reach_in_well())


## Its toy moves on by all the time it has waited.
func take_turn(reading: MotionReading) -> void:
	toy.show_off(reading, waited)
	view.show_toy(toy, waited)
	_window.render_target_update_mode = SubViewport.UPDATE_ONCE
	waited = 0.0


func wants_turn() -> bool:
	return toy != null and waited >= TURN


func live(seconds: float) -> void:
	waited += seconds
	var goal := 1.0 if get_draw_mode() in [DRAW_PRESSED, DRAW_HOVER_PRESSED] else 0.0
	if _pressed != goal:
		_pressed = move_toward(_pressed, goal, seconds * 8.0)
		pivot_offset = Vector2.ONE * size.x * 0.5
		scale = Vector2.ONE * (1.0 - 0.035 * _pressed)


func _arrange() -> void:
	view.position = Vector2.ZERO
	view.size = Vector2.ONE * size.x
	_window.size = Vector2i.ONE * maxi(2, roundi(size.x * get_window().content_scale_factor))
	_window.size_2d_override = Vector2i.ONE * maxi(2, roundi(size.x))
	_window.render_target_update_mode = SubViewport.UPDATE_ONCE
	_picture.size = view.size
	var here := Rect2(Vector2.ZERO, view.size)
	var place := ToyLayout.in_well(here, toy.reach_in_well()) if toy != null else null
	if place != null:
		view.place(place.centre, place.scale, get_window().content_scale_factor)
	else:
		view.place(here.get_center(), here.size.x * 0.5, get_window().content_scale_factor)
	_title.position = Vector2(0.0, size.x + 8.0)
	_title.size = Vector2(size.x, LABEL - 12.0)
