class_name WaterModel
extends Node3D
## The dish, the water and its candles. Centimetres; zero is the middle of the
## calm water. Away from the player is -z.

const MOST_WAVES := 20
const CELL := 0.21  # cm between two points of the water's net
const RISES := 2.5  # the ripples are drawn this much higher than worked out, or they'd be lost at this size
const FLOOR := -2.3
const FLAME := Vector3(0.0, 1.35, 0.0)  # the middle of a flame above its candle
const ONLY_SEEN := 2  # what the water must not mirror
const FASTEST := 0.55  # m/s the first ripples worth drawing run ahead
const RING_SEEN := 0.95  # s, after that nothing of it is left to see
const RING_FAR := 0.160  # m in the ripple picture

var _water := ShaderMaterial.new()
var _dish := ShaderMaterial.new()
var _wax := ShaderMaterial.new()
var _ground := ShaderMaterial.new()
var _net := MeshInstance3D.new()
var _basin := MeshInstance3D.new()
var _wall := MeshInstance3D.new()
var _candles: Array[Node3D] = []
var _bodies: Array[MeshInstance3D] = []
var _flames: Array[ShaderMaterial] = []
var _plain := _candle_mesh(1.9, false)
var _lotus := _candle_mesh(1.15, true)
var _half := Vector2.ZERO


func _init() -> void:
	_water.shader = preload("res://src/presentation/water/water.gdshader")
	_water.set_shader_parameter("ripple", preload("res://assets/water/ripple.png"))
	_dish.shader = preload("res://src/presentation/water/water_dish.gdshader")
	_wax.shader = preload("res://src/presentation/water/water_wax.gdshader")
	_ground.shader = preload("res://src/presentation/draw/soft_ground.gdshader")
	for node: MeshInstance3D in [_net, _basin, _wall]:
		add_child(node)
	_net.material_override = _water
	_basin.material_override = _dish
	_wall.material_override = _dish
	_net.layers = ONLY_SEEN
	_basin.layers = ONLY_SEEN
	var table := PlaneMesh.new()
	table.size = Vector2(19.0, 27.0)
	Solid.part(self, table, _ground, Vector3(0.0, FLOOR, 0.0)).layers = ONLY_SEEN
	for i in WaterSpec.MOST_CANDLES:
		_add_candle(i)


## The picture under the water, and the eye that sees it.
func mirror_is(picture: Texture2D, eye: Camera3D) -> void:
	_water.set_shader_parameter("mirrored", picture)
	_water.set_shader_parameter("mirror_eye", eye.position)
	_water.set_shader_parameter("mirror_way", -eye.basis.z)
	_water.set_shader_parameter("mirror_up", eye.basis.y)
	_water.set_shader_parameter("mirror_wide", tan(deg_to_rad(eye.fov) * 0.5))


func wear(look: Dictionary) -> void:
	_wax.set_shader_parameter("colour", Solid.light_of(SafeRead.color(look, "body", Color.IVORY)))
	_dish.set_shader_parameter("colour", Solid.light_of(SafeRead.color(look, "bowl", Color.DIM_GRAY)))
	var glow := Solid.light_of(SafeRead.color(look, "glow", Color.ORANGE))
	for paint: ShaderMaterial in [_wax, _dish, _water]:
		paint.set_shader_parameter("glow", glow)
	for flame in _flames:
		flame.set_shader_parameter("cold", SafeRead.float_in(look, "cold", 0.0, 0.0, 1.0))
	var petals := SafeRead.float_in(look, "petals", 0.0, 0.0, 1.0) > 0.5
	for body in _bodies:
		body.mesh = _lotus if petals else _plain


func show_toy(toy: WaterToy) -> void:
	if toy.spec.half != _half:
		_half = toy.spec.half
		_shape_dish(_half * 100.0, toy.spec.corner * 100.0)
	var lights := PackedVector3Array()
	for i in _candles.size():
		var is_there := i < toy.state.candles.size()
		_candles[i].visible = is_there
		if not is_there:
			lights.append(Vector3(0.0, 1000.0, 0.0))
			continue
		var candle := toy.state.candles[i]
		_candles[i].position = Vector3(candle.at.x, candle.high, -candle.at.y) * 100.0
		_candles[i].rotation = Vector3(candle.lean.y, 0.0, candle.lean.x)
		lights.append(_candles[i].transform * FLAME)
		var trembles := sin(toy.time * 41.0 + i * 2.0) * 0.6 + sin(toy.time * 57.0 + i) * 0.4
		# Even in still air a flame breathes a little.
		var breath := sin(toy.time * (0.9 + i * 0.13) + i * 1.7)
		var bend := Vector2(candle.flame.x, -candle.flame.y) * 0.9 + Vector2(trembles * candle.shiver * 0.16 + breath * 0.025, 0.0)
		_flames[i].set_shader_parameter("bend", bend)
		_flames[i].set_shader_parameter("tall", 1.0 + breath * 0.03 + trembles * candle.shiver * 0.12 - candle.flame.length() * 0.15)
	for paint: ShaderMaterial in [_dish, _water]:
		paint.set_shader_parameter("lights", lights)
	_show_waves(toy.state, toy.spec)
	for paint: ShaderMaterial in [_wax, _dish, _water]:
		paint.set_shader_parameter("tilt", toy.lean)
		paint.set_shader_parameter("dark", toy.dark)


## Every ring, and its echoes: a wall throws a ring back as if a second one had
## started just as far behind it.
func _show_waves(state: WaterState, spec: WaterSpec) -> void:
	var waves := PackedVector4Array()
	for ring in state.rings:
		if ring.z > RING_SEEN:
			continue
		var from := Vector2(ring.x, ring.y)
		for origin: Vector2 in [from, Vector2(2.0 * spec.half.x - from.x, from.y), Vector2(-2.0 * spec.half.x - from.x, from.y), Vector2(from.x, 2.0 * spec.half.y - from.y), Vector2(from.x, -2.0 * spec.half.y - from.y)]:
			var gap := (origin.abs() - spec.half).max(Vector2.ZERO).length()
			if gap < minf(ring.z * FASTEST + 0.01, RING_FAR) and waves.size() < MOST_WAVES:
				waves.append(Vector4(origin.x * 100.0, -origin.y * 100.0, ring.z, ring.w * RISES))
	_water.set_shader_parameter("many", waves.size())
	waves.resize(MOST_WAVES)
	_water.set_shader_parameter("waves", waves)
	_water.set_shader_parameter("slosh", Vector2(state.slosh.x, -state.slosh.y))


func _add_candle(i: int) -> void:
	var candle := Node3D.new()
	add_child(candle)
	_candles.append(candle)
	var body := Solid.part(candle, _plain, _wax)
	body.rotation.y = i * 1.3
	_bodies.append(body)
	var flame := ShaderMaterial.new()
	flame.shader = preload("res://src/presentation/water/water_flame.gdshader")
	var card := QuadMesh.new()
	card.size = Vector2(2.7, 3.9)
	card.subdivide_depth = 10
	Solid.part(candle, card, flame, Vector3(0.0, 1.30, 0.0))
	_flames.append(flame)


func _shape_dish(half: Vector2, corner: float) -> void:
	_net.mesh = Solid.net(half + Vector2.ONE * 0.05, corner + 0.05, CELL)
	_net.custom_aabb = AABB(Vector3(-half.x, -2.0, -half.y), Vector3(half.x * 2.0, 4.0, half.y * 2.0))
	_basin.mesh = Solid.framed(half, corner, [[-1.6, FLOOR], [-0.5, FLOOR], [0.30, -1.5], [0.66, -0.3], [0.80, 0.50], [0.80, 0.72], [0.72, 0.83], [0.58, 0.88], [0.42, 0.88], [0.28, 0.82], [0.20, 0.70]])
	_wall.mesh = Solid.framed(half, corner, [[0.20, 0.70], [0.10, 0.35], [0.02, -0.2], [-0.12, -1.2]])
	_ground.set_shader_parameter("half_shape", half)
	_ground.set_shader_parameter("corner", corner)


## A candle as it floats: only a few millimetres of it are above the water.
static func _candle_mesh(wide: float, petals: bool) -> ArrayMesh:
	var line := [[wide * 0.80, -1.5], [wide * 0.95, -0.4], [wide, 0.05], [wide * 0.985, 0.24], [wide * 0.92, 0.36], [wide * 0.80, 0.41], [wide * 0.66, 0.40], [wide * 0.52, 0.34], [wide * 0.36, 0.31], [0.055, 0.30], [0.045, 0.85], [0.0, 0.88]]
	var mesh := Solid.turned(line, 32 if petals else 48)
	if not petals:
		return mesh
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var corners := PackedInt32Array()
	for ring: Array in [[8, 0.0, 0.95, 1.98, 0.72, 0.60], [8, 0.5, 0.88, 1.50, 1.02, 0.46]]:
		for i: int in ring[0]:
			_add_petal(points, ways, corners, (i + ring[1]) * TAU / ring[0], ring)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = ways
	arrays[Mesh.ARRAY_INDEX] = corners
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## `ring`: how many, turned by, root radius, tip radius, tip height, half width.
static func _add_petal(points: PackedVector3Array, ways: PackedVector3Array, corners: PackedInt32Array, turn: float, ring: Array) -> void:
	const LONG := 7
	const WIDE := 4
	var first := points.size()
	var out := Vector3(cos(turn), 0.0, sin(turn))
	var side := Vector3(-out.z, 0.0, out.x)
	var place := func(u: float, v: float) -> Vector3:
		# Cupped across, and curling up towards a soft point.
		var width: float = ring[5] * pow(sin(PI * clampf(0.16 + u * 0.84, 0.0, 1.0)), 0.7)
		var far: float = lerpf(ring[2], ring[3], sin(u * PI * 0.5))
		var high: float = lerpf(-0.10, ring[4], u * u * 0.55 + u * 0.45) + v * v * 0.16 * sin(PI * minf(u + 0.2, 1.0))
		return out * (far - v * v * 0.10) + side * width * v + Vector3.UP * high
	for row in LONG + 1:
		for i in WIDE + 1:
			var u := row / float(LONG)
			var v := i / float(WIDE) * 2.0 - 1.0
			points.append(place.call(u, v))
			var along: Vector3 = place.call(minf(u + 0.02, 1.0), v * 0.98) - place.call(maxf(u - 0.02, 0.0), v * 0.98)
			var over: Vector3 = side + Vector3.UP * v * 0.45 - out * v * 0.25
			ways.append(over.cross(along).normalized())
			if row < LONG and i < WIDE:
				var at := first + row * (WIDE + 1) + i
				corners.append_array([at, at + 1, at + WIDE + 1, at + 1, at + WIDE + 2, at + WIDE + 1])
