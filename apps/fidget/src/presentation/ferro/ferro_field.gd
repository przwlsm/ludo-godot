class_name FerroField
extends SubViewport
## The liquid's height at 130 000 points, made from its lumps by the graphics
## chip. The toy's own shader makes a smooth, shiny surface of it.

const CELLS := Vector2i(280, 470)

## The highest the liquid stands now (mm).
var highest := 0.0

var _paint := ShaderMaterial.new()
var _whole := ColorRect.new()


func _init() -> void:
	size = CELLS
	disable_3d = true
	render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_paint.shader = preload("res://src/presentation/ferro/ferro_height.gdshader")
	_whole.size = CELLS
	_whole.material = _paint
	add_child(_whole)


## A small picture needs only half as many points each way.
func be_small() -> void:
	size = CELLS / 2
	_whole.size = size


func show_state(state: FerroState, spec: FerroSpec) -> void:
	var lumps := PackedVector4Array()
	var talls := PackedFloat32Array()
	var low := Vector2.INF
	var high := -Vector2.INF
	var tallest := 0.0
	for i in FerroSpec.COUNT:
		var at := state.place[i] * 1000.0
		var lean := state.lean[i] * 1000.0
		lumps.append(Vector4(at.x, -at.y, lean.x, -lean.y))
		talls.append(state.tall[i])
		low = low.min(Vector2(at.x, -at.y))
		high = high.max(Vector2(at.x, -at.y))
		tallest = maxf(tallest, state.tall[i])
	highest = 1.7 + tallest * (2.2 + spec.apart * 1350.0)
	_paint.set_shader_parameter("patch_at", Vector4(low.x, low.y, high.x, high.y))
	_paint.set_shader_parameter("lumps", lumps)
	_paint.set_shader_parameter("talls", talls)
	_paint.set_shader_parameter("size", spec.half * 2000.0)
	_paint.set_shader_parameter("apart", spec.apart * 1000.0)
	render_target_update_mode = SubViewport.UPDATE_ONCE
