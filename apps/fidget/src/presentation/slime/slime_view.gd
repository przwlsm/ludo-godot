class_name SlimeView
extends ToyView
## The dish is drawn by the toy's own shader; the slab in it is a net of
## triangles that moves with the slime, so its colours swirl as real ones do.

const UNIT := 0.03  # m
const LOOK := ["body", "second", "third", "glow"]

var _field := SlimeField.new()
var _mirror := StudioMirror.new(0.07, 0.42)
var _slab := MeshInstance2D.new()
var _mesh := ArrayMesh.new()
var _skin := ShaderMaterial.new()
var _arrays := []
var _homes := PackedVector2Array()
var _scale := 1.0
var _middle := Vector2.ZERO


func _init() -> void:
	super(preload("res://src/presentation/slime/slime_dish.gdshader"), preload("res://src/presentation/slime/slime_dish_card.gdshader"), UNIT)
	add_child(_field)
	add_child(_mirror)
	_skin.shader = preload("res://src/presentation/slime/slime.gdshader")
	_skin.set_shader_parameter("slopes", _field.get_texture())
	_skin.set_shader_parameter("studio", _mirror.get_texture())
	_skin.set_shader_parameter("marble", preload("res://assets/slime/marble.png"))
	_skin.set_shader_parameter("flakes", preload("res://assets/slime/flakes.png"))
	_slab.mesh = _mesh
	_slab.material = _skin
	add_child(_slab)
	_arrays.resize(Mesh.ARRAY_MAX)
	var corners := PackedInt32Array()
	for row in SlimeSpec.ROWS - 1:
		for column in SlimeSpec.COLUMNS - 1:
			var at := row * SlimeSpec.COLUMNS + column
			corners.append_array([at, at + 1, at + SlimeSpec.COLUMNS, at + 1, at + SlimeSpec.COLUMNS + 1, at + SlimeSpec.COLUMNS])
	_arrays[Mesh.ARRAY_INDEX] = corners


func as_card(corner: float) -> void:
	super(corner)
	_field.be_small()


func place(centre: Vector2, units_per_metre: float, pixels_per_unit: float) -> void:
	super(centre, units_per_metre, pixels_per_unit)
	_middle = centre
	_scale = units_per_metre
	_slab.position = centre
	_slab.scale = Vector2(units_per_metre, -units_per_metre) * 0.001
	_skin.set_shader_parameter("pixel", 1.2 / maxf(units_per_metre * 0.001 * pixels_per_unit, 0.01))


func wear(data: Dictionary) -> void:
	for part: String in LOOK:
		_skin.set_shader_parameter(part, SafeRead.color(data, part, Color.GRAY).srgb_to_linear())
	for part: String in ["pearl", "glitter", "clear"]:
		_skin.set_shader_parameter(part, SafeRead.float_in(data, part, 0.0, 0.0, 1.0))


func show_toy(toy: RefCounted, _seconds: float) -> void:
	var slime := toy as SlimeToy
	_field.show_state(slime.state, slime.spec)
	if _homes.is_empty():
		for i in SlimeSpec.COUNT:
			_homes.append(slime.spec.home(i) * 1000.0)
		_arrays[Mesh.ARRAY_TEX_UV] = _homes
	_arrays[Mesh.ARRAY_VERTEX] = Transform2D(0.0, Vector2.ONE * 1000.0, 0.0, Vector2.ZERO) * slime.state.place
	_mesh.clear_surfaces()
	_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, _arrays)
	for paint: ShaderMaterial in [_paint, _skin]:
		paint.set_shader_parameter("bed", slime.spec.half * 1000.0)
		paint.set_shader_parameter("corner", slime.spec.corner * 1000.0)
		paint.set_shader_parameter("tilt", slime.lean)
		paint.set_shader_parameter("dark", slime.dark)
