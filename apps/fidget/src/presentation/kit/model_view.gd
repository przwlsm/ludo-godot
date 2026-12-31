class_name ModelView
extends ToyView
## For toys that are real 3D models: the table is drawn as for every toy, the
## model in a window of its own, just large enough for it. Centimetres.

const STEP := 64  # px: the window only changes size in steps, not at every frame

var _window := SubViewport.new()
var _picture := TextureRect.new()
var _shows := 10.0
var _wide := 1.0


## `shows`: how much the window shows across, `middle`: what lies in its middle,
## `down`: how far the eye looks down (rad), `away`: how far it is, `wide`: the
## window's width as a share of its height, for slim toys.
func _init(model: Node3D, shows: float, middle: Vector3, down: float, away: float, wide := 1.0) -> void:
	super(preload("res://src/presentation/draw/plain_table.gdshader"), preload("res://src/presentation/draw/plain_table_card.gdshader"), shows * 0.0033)
	_shows = shows
	_wide = wide
	_window.own_world_3d = true
	_window.transparent_bg = true
	_window.msaa_3d = Viewport.MSAA_4X
	_window.size = Vector2i.ONE * STEP * 4
	_window.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_window)
	_window.add_child(model)
	var eye := Camera3D.new()
	eye.fov = rad_to_deg(2.0 * atan(shows * 0.5 / away))
	eye.near = away - shows
	eye.far = away + shows * 2.0
	eye.position = middle + Vector3(0.0, sin(down), cos(down)) * away
	eye.rotation.x = -down
	_window.add_child(eye)
	_picture.texture = _window.get_texture()
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var laid_on := CanvasItemMaterial.new()
	laid_on.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_picture.material = laid_on
	add_child(_picture)


func place(centre: Vector2, units_per_metre: float, pixels_per_unit: float) -> void:
	super(centre, units_per_metre, pixels_per_unit)
	var side := units_per_metre * _shows * 0.01
	_picture.size = Vector2(_wide, 1.0) * side
	_picture.position = centre - _picture.size * 0.5
	var pixels := clampi(ceili(side * pixels_per_unit / STEP), 2, 24) * STEP
	if _window.size.y != pixels:
		_window.size = Vector2i(roundi(pixels * _wide), pixels)


func show_toy(toy: RefCounted, _seconds: float) -> void:
	_paint.set_shader_parameter("tilt", toy.lean)
	_paint.set_shader_parameter("dark", toy.dark)
	_window.render_target_update_mode = SubViewport.UPDATE_ONCE
