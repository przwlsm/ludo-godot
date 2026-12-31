class_name WaterView
extends ModelView
## Shows the dish, with a second eye under the water for what it mirrors.

const SHOWS := 19.6  # cm
const AWAY := WaterToy.AWAY * 100.0
const MIDDLE := Vector3(0.0, WaterToy.MIDDLE * 100.0, 0.0)

var _model := WaterModel.new()
var _mirror := SubViewport.new()


func _init() -> void:
	super(_model, SHOWS, MIDDLE, WaterToy.LOOKS_DOWN, AWAY)
	_mirror.transparent_bg = true
	_mirror.size = Vector2i.ONE * STEP * 2
	_mirror.render_target_update_mode = SubViewport.UPDATE_ONCE
	# Inside the window, so that it sees the same things and is painted first.
	_window.add_child(_mirror)
	var eye := Camera3D.new()
	eye.fov = rad_to_deg(2.0 * atan(SHOWS * 0.5 / AWAY))
	eye.near = AWAY - SHOWS
	eye.far = AWAY + SHOWS * 2.0
	eye.position = (MIDDLE + Vector3(0.0, sin(WaterToy.LOOKS_DOWN), cos(WaterToy.LOOKS_DOWN)) * AWAY) * Vector3(1.0, -1.0, 1.0)
	eye.rotation.x = WaterToy.LOOKS_DOWN
	eye.cull_mask = 1
	_mirror.add_child(eye)
	_model.mirror_is(_mirror.get_texture(), eye)


func place(centre: Vector2, units_per_metre: float, pixels_per_unit: float) -> void:
	super(centre, units_per_metre, pixels_per_unit)
	if _mirror.size != _window.size / 2:
		_mirror.size = _window.size / 2


func wear(look: Dictionary) -> void:
	_model.wear(look)


func show_toy(toy: RefCounted, seconds: float) -> void:
	super(toy, seconds)
	_mirror.render_target_update_mode = SubViewport.UPDATE_ONCE
	_model.show_toy(toy as WaterToy)
