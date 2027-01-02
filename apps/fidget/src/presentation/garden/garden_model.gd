class_name GardenModel
extends Node3D
## The stone bowl, its moss and the flowers of one month. Centimetres.

const TABLE := -1.9
const SLIDES := 14.0

var _bowl := Node3D.new()
var _kinds: Array[MultiMesh] = []
var _halos := MultiMesh.new()
var _flower := ShaderMaterial.new()
var _moss := ShaderMaterial.new()
var _stone := ShaderMaterial.new()
var _halo := ShaderMaterial.new()


func _init() -> void:
	_flower.shader = preload("res://src/presentation/garden/garden_flower.gdshader")
	_moss.shader = preload("res://src/presentation/garden/garden_moss.gdshader")
	_halo.shader = preload("res://src/presentation/garden/garden_halo.gdshader")
	_stone.shader = preload("res://src/presentation/draw/studio_metal.gdshader")
	_stone.set_shader_parameter("is_metal", 0.0)
	_stone.set_shader_parameter("rough", 0.30)
	_moss.set_shader_parameter("grain", preload("res://assets/garden/moss.png"))
	add_child(_bowl)
	Solid.part(_bowl, Solid.turned([[2.7, TABLE], [2.9, TABLE + 0.10], [4.2, -1.1], [4.95, -0.1], [5.08, 0.32], [5.02, 0.44], [4.90, 0.46], [4.80, 0.38], [4.72, 0.0]], 72), _stone)
	var hill := []
	for i in 15:
		var out := 4.78 * (1.0 - i / 14.0)
		hill.append([out, 0.05 + 0.45 * (1.0 - pow(out / 4.78, 2.2))])
	Solid.part(_bowl, Solid.turned(hill, 60), _moss)
	for kind in GardenPlan.SHAPES:
		_kinds.append(_many(FlowerMesh.of(kind), _flower, true).multimesh)
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 3.2
	_many(card, _halo, false, _halos).sorting_offset = 20.0
	var ground := ShaderMaterial.new()
	ground.shader = preload("res://src/presentation/draw/soft_ground.gdshader")
	for pair: Array in [["half_shape", Vector2(3.9, 3.6)], ["corner", 3.6], ["soft", 2.4], ["aside", Vector2(0.6, 0.7)], ["ends", Vector2(6.6, 7.0)]]:
		ground.set_shader_parameter(pair[0], pair[1])
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * 14.0
	Solid.part(_bowl, sheet, ground, Vector3(0.0, TABLE, 0.0)).sorting_offset = -20.0


func wear(look: Dictionary) -> void:
	_stone.set_shader_parameter("colour", Solid.light_of(SafeRead.color(look, "body", Color.DIM_GRAY)))


func show_toy(toy: GardenToy) -> void:
	_bowl.position.x = toy.slide * SLIDES
	var used := PackedInt32Array()
	used.resize(GardenPlan.SHAPES)
	var halos := 0
	var lamps := PackedVector4Array()
	var colours := PackedVector3Array()
	for i in toy.flowers.size():
		var flower := toy.flowers[i]
		var kind: Array = GardenPlan.KINDS.get(flower.toy, [0, "#FFFFFF"])
		var colour := Color(kind[1]).srgb_to_linear()
		var many := _kinds[kind[0]]
		var at := used[kind[0]]
		used[kind[0]] += 1
		many.set_instance_transform(at, GardenPlan.stands(i))
		many.set_instance_color(at, colour)
		many.set_instance_custom_data(at, Color(toy.grown[i], 1.0 if flower.glows else 0.0, toy.nods[i].x, toy.nods[i].y))
		if flower.glows and toy.grown[i] > 0.7:
			var bright := smoothstep(0.7, 1.0, toy.grown[i]) * (0.92 + 0.08 * sin(toy.time * 1.4 + i))
			var head := GardenPlan.head(i) + Vector3(toy.nods[i].x, 0.25, toy.nods[i].y)
			_halos.set_instance_transform(halos, Transform3D(Basis.IDENTITY, head))
			_halos.set_instance_color(halos, colour.lerp(Color(1.0, 0.75, 0.4), 0.35) * bright)
			lamps.append(Vector4(head.x, head.y, head.z, bright * 0.8))
			colours.append(Vector3(colour.r, colour.g, colour.b) * 0.7 + Vector3(0.3, 0.2, 0.1))
			halos += 1
	for i in _kinds.size():
		_kinds[i].visible_instance_count = used[i]
	_halos.visible_instance_count = halos
	_moss.set_shader_parameter("lamp_count", halos)
	if halos > 0:
		_moss.set_shader_parameter("lamps", lamps)
		_moss.set_shader_parameter("lamp_colours", colours)
	_flower.set_shader_parameter("now", toy.time)
	for paint: ShaderMaterial in [_flower, _moss, _stone]:
		paint.set_shader_parameter("tilt", toy.lean)
	for paint: ShaderMaterial in [_flower, _moss, _stone, _halo]:
		paint.set_shader_parameter("dark", toy.dark)


func _many(mesh: Mesh, paint: Material, custom: bool, many := MultiMesh.new()) -> MultiMeshInstance3D:
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = custom
	many.mesh = mesh
	many.instance_count = GardenPlan.BED
	many.visible_instance_count = 0
	var shown := MultiMeshInstance3D.new()
	shown.multimesh = many
	shown.material_override = paint
	shown.custom_aabb = AABB(Vector3(-7, -2, -7), Vector3(14, 8, 14))
	_bowl.add_child(shown)
	return shown
