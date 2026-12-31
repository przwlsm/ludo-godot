class_name SlimeField
extends SubViewport
## How the slime's surface slopes, drawn by the graphics chip from its dents and
## bubbles.

const CELLS := Vector2i(180, 306)
const NET := Vector2i(44, 75)
const MOST := 26

var _dents := ShaderMaterial.new()
var _bubbles := ShaderMaterial.new()


func _init() -> void:
	size = CELLS
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	_dents.shader = preload("res://src/presentation/slime/slime_height.gdshader")
	_bubbles.shader = preload("res://src/presentation/slime/slime_bubbles.gdshader")
	_add(_net(), _dents)
	_add(_patches(), _bubbles)


## A small picture needs only half as many points each way.
func be_small() -> void:
	size = CELLS / 2
	for paint: ShaderMaterial in [_dents, _bubbles]:
		paint.set_shader_parameter("cells", Vector2(size))


func show_state(state: SlimeState, spec: SlimeSpec) -> void:
	var dents := PackedVector4Array()
	var deep := spec.deep * 1000.0
	var wide := spec.wide * 1000.0
	for grab in state.grabs:
		if dents.size() < MOST - SlimeSpec.DENTS:
			dents.append(Vector4(grab.at.x * 1000.0, -grab.at.y * 1000.0, (grab.press * 0.75 + grab.set_in * 0.45) * deep, wide))
	for dent in state.dents:
		dents.append(Vector4(dent.x * 1000.0, -dent.y * 1000.0, dent.z * deep, dent.w * wide))
	_hand(_dents, "dent", dents, MOST, spec)
	var bubbles := PackedVector4Array()
	for bubble in state.bubbles:
		bubbles.append(Vector4(bubble.x * 1000.0, -bubble.y * 1000.0, bubble.z * 1000.0, bubble.w))
	_hand(_bubbles, "bubble", bubbles, SlimeSpec.BUBBLES, spec)
	render_target_update_mode = SubViewport.UPDATE_ONCE


func _hand(paint: ShaderMaterial, what: String, list: PackedVector4Array, most: int, spec: SlimeSpec) -> void:
	paint.set_shader_parameter(what + "_count", list.size())
	paint.set_shader_parameter("size", spec.half * 2000.0)
	if not list.is_empty():
		list.resize(most)
		paint.set_shader_parameter(what + "s", list)


func _add(mesh: Mesh, paint: ShaderMaterial) -> void:
	var part := MeshInstance2D.new()
	part.mesh = mesh
	part.material = paint
	add_child(part)


static func _net() -> ArrayMesh:
	var points := PackedVector2Array()
	var corners := PackedInt32Array()
	for y in NET.y + 1:
		for x in NET.x + 1:
			points.append(Vector2(x, y) / Vector2(NET) - Vector2.ONE * 0.5)
			if x < NET.x and y < NET.y:
				var at := y * (NET.x + 1) + x
				corners.append_array([at, at + 1, at + NET.x + 1, at + 1, at + NET.x + 2, at + NET.x + 1])
	return _mesh(points, PackedVector2Array(), corners)


## Four corners for each bubble, numbered in their x.
static func _patches() -> ArrayMesh:
	var points := PackedVector2Array()
	var ways := PackedVector2Array()
	var corners := PackedInt32Array()
	for i in SlimeSpec.BUBBLES:
		for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
			points.append(Vector2(points.size(), 0.0))
			ways.append(way)
		var at := i * 4
		corners.append_array([at, at + 1, at + 2, at + 1, at + 3, at + 2])
	return _mesh(points, ways, corners)


static func _mesh(points: PackedVector2Array, ways: PackedVector2Array, corners: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = corners
	if not ways.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = ways
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
