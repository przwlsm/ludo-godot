class_name SandField
extends Node
## The sand's surface: a height for each of 130 000 points, moved by the graphics
## chip. Two pictures take turns, each made from the other; a third holds what
## the eye needs (slopes and shadows).

const CELLS := Vector2i(280, 470)
const REST := 40  # quiet frames before it stops working

var _steps: Array[SubViewport] = []
var _paints: Array[ShaderMaterial] = []
var _light: SubViewport
var _quiet := 0
var _fresh := 2
var _turn := 0


func _init() -> void:
	for i in 2:
		_steps.append(_picture(preload("res://src/presentation/sand/sand_step.gdshader")))
	_light = _picture(preload("res://src/presentation/sand/sand_light.gdshader"))
	for i in 2:
		_paints[i].set_shader_parameter("before", _steps[1 - i].get_texture())
	_paints[2].set_shader_parameter("sand", _steps[1].get_texture())
	begin(null)


## Starts from an earlier print, or smooth.
func begin(from: Image) -> void:
	var start := from
	if start == null or start.get_size() != CELLS:
		start = Image.create_empty(CELLS.x, CELLS.y, false, Image.FORMAT_RGB8)
		start.fill(Color8(128, 0, 0))
	_paints[0].set_shader_parameter("start", ImageTexture.create_from_image(start))
	_fresh = 2
	_wake()


func texture() -> Texture2D:
	return _light.get_texture()


## The surface as it is now, or null where nothing is drawn (tests).
func print_now() -> Image:
	return _steps[1].get_texture().get_image()


func move(toy: SandToy) -> void:
	var busy := not toy.strokes.is_empty() or toy.loose > 0.0 or toy.downhill != Vector2.ZERO
	_quiet = 0 if busy else _quiet + 1
	if _quiet > REST:
		return
	_wake()
	var spec := toy.spec
	var lines := PackedVector4Array()
	var tools := PackedVector4Array()
	for stroke in toy.strokes:
		lines.append(Vector4(stroke.from.x, -stroke.from.y, stroke.to.x, -stroke.to.y) * 1000.0)
		tools.append(Vector4(stroke.tool.x * 1000.0, stroke.tool.y * 1000.0, spec.ridge(stroke.tool) * 1000.0, 1.0 if stroke.starts else 0.0))
	lines.resize(SandToy.MOST_STROKES)
	tools.resize(SandToy.MOST_STROKES)
	_turn += 1
	for i in 2:
		var paint := _paints[i]
		paint.set_shader_parameter("fresh", i == 0 and _fresh > 0)
		paint.set_shader_parameter("size", spec.half * 2000.0)
		paint.set_shader_parameter("steepest", spec.steepest)
		paint.set_shader_parameter("lines", lines)
		paint.set_shader_parameter("tools", tools)
		paint.set_shader_parameter("count", toy.strokes.size() if i == 0 else 0)
		paint.set_shader_parameter("heaps_to", spec.tooth_gap * 500.0 if toy.is_raking() else 100.0)
		paint.set_shader_parameter("loose", toy.loose)
		paint.set_shader_parameter("downhill", Vector2(toy.downhill.x, -toy.downhill.y))
		# Loose sand evens out over long and short ways in turn.
		paint.set_shader_parameter("hop", 1 if toy.loose < 0.05 and toy.downhill == Vector2.ZERO else [1, 10, 4, 15, 3, 7][(_turn * 2 + i) % 6])
	_paints[2].set_shader_parameter("size", spec.half * 2000.0)
	_fresh = maxi(0, _fresh - 1)


## Works for one frame.
func _wake() -> void:
	for view: SubViewport in _steps + [_light]:
		view.render_target_update_mode = SubViewport.UPDATE_ONCE


func _picture(shader: Shader) -> SubViewport:
	var view := SubViewport.new()
	view.size = CELLS
	view.disable_3d = true
	view.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	var paint := ShaderMaterial.new()
	paint.shader = shader
	_paints.append(paint)
	var whole := ColorRect.new()
	whole.size = CELLS
	whole.material = paint
	view.add_child(whole)
	add_child(view)
	return view
