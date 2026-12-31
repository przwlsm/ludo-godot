class_name Solid
extends RefCounted
## Shapes for the toys that are real 3D models.

const BEND := 0.95  # rad: softer bends than this are rounded


## A shape turned on a lathe: [radius, height] from below, the outside on the
## right hand. Soft bends are rounded, sharp corners stay crisp.
static func turned(line: Array, around := 56) -> ArrayMesh:
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var corners := PackedInt32Array()
	for i in line.size() - 1:
		var outs := _ends_of(line, i)
		var first := points.size()
		for turn in around + 1:
			var way := Vector2.from_angle(TAU * turn / around)
			for end in 2:
				points.append(Vector3(way.x * line[i + end][0], line[i + end][1], way.y * line[i + end][0]))
				ways.append(Vector3(way.x * outs[end].x, outs[end].y, way.y * outs[end].x))
			if turn < around:
				var at := first + turn * 2
				corners.append_array([at, at + 2, at + 1, at + 2, at + 3, at + 1])
	return mesh_of(points, ways, corners)


## A plate with round corners and a soft upper edge: half its size, from the
## height `low` to `high`.
static func slab(half: Vector2, corner: float, low: float, high: float, bevel: float) -> ArrayMesh:
	const EACH := 10
	var edge := PackedVector2Array()  # where round the plate, and which way is out
	var outs := PackedVector2Array()
	for quarter in 4:
		var middle: Vector2 = (half - Vector2.ONE * corner) * [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][quarter]
		for i in EACH + 1:
			var out := Vector2.from_angle((quarter + i / float(EACH)) * PI * 0.5)
			edge.append(middle + out * corner)
			outs.append(out)
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var corners := PackedInt32Array()
	# Rings from the foot to the top: how far in, how high, how much it faces up.
	var rings := [[0.0, low, 0.0], [0.0, high - bevel, 0.0], [bevel * 0.29, high - bevel * 0.29, 0.7071], [bevel, high, 1.0]]
	var count := edge.size()
	for ring: Array in rings:
		for i in count:
			var at: Vector2 = edge[i] - outs[i] * ring[0]
			points.append(Vector3(at.x, ring[1], at.y))
			var side: float = sqrt(1.0 - ring[2] * ring[2])
			ways.append(Vector3(outs[i].x * side, ring[2], outs[i].y * side))
	for ring in rings.size() - 1:
		for i in count:
			var a := ring * count + i
			var b := ring * count + (i + 1) % count
			corners.append_array([a, b, a + count, b, b + count, a + count])
	var top := points.size()
	points.append(Vector3(0.0, high, 0.0))
	ways.append(Vector3.UP)
	for i in count:
		corners.append_array([top, (rings.size() - 1) * count + i, (rings.size() - 1) * count + (i + 1) % count])
	return mesh_of(points, ways, corners)


## A bar bent round a dish with round corners: `half` and `corner` give the way
## it takes, `line` its shape as [outwards, height], as for `turned`.
static func framed(half: Vector2, corner: float, line: Array) -> ArrayMesh:
	const BENDS := 12
	const STRAIGHT := 10
	var way := PackedVector2Array()
	var outs := PackedVector2Array()
	for quarter in 4:
		var middle: Vector2 = (half - Vector2.ONE * corner) * [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][quarter]
		var next: Vector2 = (half - Vector2.ONE * corner) * [Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1)][quarter]
		for i in BENDS:
			var out := Vector2.from_angle((quarter + i / float(BENDS)) * PI * 0.5)
			way.append(middle + out * corner)
			outs.append(out)
		var ahead := Vector2.from_angle((quarter + 1) * PI * 0.5)
		for i in STRAIGHT:
			way.append(middle.lerp(next, i / float(STRAIGHT)) + ahead * corner)
			outs.append(ahead)
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var corners := PackedInt32Array()
	for edge in line.size() - 1:
		var ends := _ends_of(line, edge)
		var first := points.size()
		for i in way.size() + 1:
			var k := i % way.size()
			for end in 2:
				var at: Vector2 = way[k] + outs[k] * line[edge + end][0]
				points.append(Vector3(at.x, line[edge + end][1], at.y))
				ways.append(Vector3(outs[k].x * ends[end].x, ends[end].y, outs[k].y * ends[end].x))
			if i < way.size():
				var at := first + i * 2
				corners.append_array([at, at + 2, at + 1, at + 2, at + 3, at + 1])
	return mesh_of(points, ways, corners)


## A nut: flat sides, their upper edges cut off.
static func prism(sides: int, radius: float, low: float, high: float, bevel: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var corners := PackedInt32Array()
	var rings := [[radius, low], [radius, high - bevel], [radius - bevel * 1.6, high]]
	for i in sides:
		var one := Vector2.from_angle(TAU * i / sides)
		var other := Vector2.from_angle(TAU * (i + 1) / sides)
		var out := (one + other).normalized()
		for ring in 2:
			var way := Vector3(out.x, 0.0, out.y) if ring == 0 else Vector3(out.x * 0.53, 0.85, out.y * 0.53)
			_flat(points, ways, corners, [_on(one, rings[ring]), _on(other, rings[ring]), _on(other, rings[ring + 1]), _on(one, rings[ring + 1])], way)
		_flat(points, ways, corners, [_on(one, rings[2]), _on(other, rings[2]), Vector3(0.0, high, 0.0)], Vector3.UP)
	return mesh_of(points, ways, corners)


## Closed rings laid over each other from below, each as half its size, corner and
## height, and the last one filled: caps, knobs. Each ring turns the light softly.
static func loft(rings: Array) -> ArrayMesh:
	const EACH := 9
	var count := 4 * (EACH + 1)
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var corners := PackedInt32Array()
	for ring: Array in rings:
		var half: Vector2 = ring[0]
		for quarter in 4:
			var middle: Vector2 = (half - Vector2.ONE * ring[1]) * [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][quarter]
			for i in EACH + 1:
				var out := Vector2.from_angle((quarter + i / float(EACH)) * PI * 0.5)
				var at: Vector2 = middle + out * ring[1]
				points.append(Vector3(at.x, ring[2], at.y))
				ways.append(Vector3(out.x, 0.0, out.y))
	for ring in rings.size():
		for i in count:
			var out := ways[ring * count + i]
			var sum := Vector3.ZERO
			for edge: int in [ring - 1, ring]:
				if edge < 0 or edge >= rings.size() - 1:
					continue
				var along := points[(edge + 1) * count + i] - points[edge * count + i]
				sum += (out * along.y - Vector3.UP * along.dot(out)).normalized()
			if ring == rings.size() - 1:
				sum = Vector3.UP
			ways[ring * count + i] = sum.normalized()
	for ring in rings.size() - 1:
		for i in count:
			var a := ring * count + i
			var b := ring * count + (i + 1) % count
			corners.append_array([a, b, a + count, b, b + count, a + count])
	var last := (rings.size() - 1) * count
	points.append(Vector3(0.0, rings[-1][2], 0.0))
	ways.append(Vector3.UP)
	for i in count:
		corners.append_array([points.size() - 1, last + i, last + (i + 1) % count])
	return mesh_of(points, ways, corners)


## A shape seen from the side, [z, y] with its outside on the right hand, drawn out
## to both sides, with side walls; the edges are cut off by `bevel`.
static func drawn_out(line: Array, half: float, bevel: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var corners := PackedInt32Array()
	var middle := Vector2.ZERO
	for at: Array in line:
		middle += Vector2(at[0], at[1]) / line.size()
	for edge in line.size() - 1:
		var ends := _ends_of(line, edge)
		var one := Vector2(line[edge][0], line[edge][1])
		var other := Vector2(line[edge + 1][0], line[edge + 1][1])
		var first := points.size()
		for x: float in [-half + bevel, half - bevel]:
			for end in 2:
				var at := one if end == 0 else other
				points.append(Vector3(x, at.y, at.x))
				ways.append(Vector3(0.0, ends[end].y, ends[end].x))
		corners.append_array([first, first + 1, first + 2, first + 1, first + 3, first + 2])
		for side: float in [-1.0, 1.0]:
			first = points.size()
			for end in 2:
				var at := one if end == 0 else other
				var inner := at - ends[end] * bevel
				points.append(Vector3(side * (half - bevel), at.y, at.x))
				ways.append(Vector3(side * 0.7071, ends[end].y * 0.7071, ends[end].x * 0.7071))
				points.append(Vector3(side * half, inner.y, inner.x))
				ways.append(ways[-1])
			corners.append_array([first, first + 2, first + 1, first + 1, first + 2, first + 3] if side > 0.0 else [first, first + 1, first + 2, first + 1, first + 3, first + 2])
			first = points.size()
			for at: Vector2 in [one - ends[0] * bevel, other - ends[1] * bevel, middle]:
				points.append(Vector3(side * half, at.y, at.x))
				ways.append(Vector3(side, 0.0, 0.0))
			corners.append_array([first, first + 1, first + 2] if side > 0.0 else [first, first + 2, first + 1])
	return mesh_of(points, ways, corners)


## A flat net with round corners, for shaders that work something out at its points.
static func net(half: Vector2, corner: float, cell: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var ways := PackedVector3Array()
	var corners := PackedInt32Array()
	var across := ceili(half.x * 2.0 / cell)
	var down := ceili(half.y * 2.0 / cell)
	for row in down + 1:
		var z := (row / float(down) * 2.0 - 1.0) * half.y
		var past := clampf(absf(z) - half.y + corner, 0.0, corner)
		var wide := half.x - corner + sqrt(corner * corner - past * past)
		for i in across + 1:
			points.append(Vector3((i / float(across) * 2.0 - 1.0) * wide, 0.0, z))
			ways.append(Vector3.UP)
			if row < down and i < across:
				var at := row * (across + 1) + i
				corners.append_array([at, at + 1, at + across + 1, at + 1, at + across + 2, at + across + 1])
	return mesh_of(points, ways, corners)


static func hoop(radius: float, wire: float) -> TorusMesh:
	var ring := TorusMesh.new()
	ring.inner_radius = radius - wire
	ring.outer_radius = radius + wire
	ring.rings = 72
	ring.ring_segments = 14
	return ring


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func part(under: Node3D, mesh: Mesh, paint: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = mesh
	made.material_override = paint
	made.position = at
	under.add_child(made)
	return made


## The shaders work in real light, not in screen colours.
static func light_of(colour: Color) -> Vector3:
	var light := colour.srgb_to_linear()
	return Vector3(light.r, light.g, light.b)


static func _on(way: Vector2, ring: Array) -> Vector3:
	return Vector3(way.x * ring[0], ring[1], way.y * ring[0])


static func _flat(points: PackedVector3Array, ways: PackedVector3Array, corners: PackedInt32Array, face: Array, way: Vector3) -> void:
	var first := points.size()
	for at: Vector3 in face:
		points.append(at)
		ways.append(way)
	for i in range(1, face.size() - 1):
		corners.append_array([first, first + i, first + i + 1])


## Which way is out at both ends of an edge.
static func _ends_of(line: Array, edge: int) -> PackedVector2Array:
	var out := _out_of(line, edge)
	var ends := PackedVector2Array([out, out])
	if edge > 0 and absf(out.angle_to(_out_of(line, edge - 1))) < BEND:
		ends[0] = _shared(line, edge, edge - 1)
	if edge < line.size() - 2 and absf(out.angle_to(_out_of(line, edge + 1))) < BEND:
		ends[1] = _shared(line, edge, edge + 1)
	return ends


static func _out_of(line: Array, edge: int) -> Vector2:
	return Vector2(line[edge + 1][1] - line[edge][1], line[edge][0] - line[edge + 1][0]).normalized()


## Two edges share a direction where they meet; the wider one has more say, so
## flat faces stay flat and only the bevels are rounded.
static func _shared(line: Array, one: int, other: int) -> Vector2:
	var sum := Vector2.ZERO
	for edge: int in [one, other]:
		sum += _out_of(line, edge) * Vector2(line[edge][0], line[edge][1]).distance_squared_to(Vector2(line[edge + 1][0], line[edge + 1][1]))
	return sum.normalized()


static func mesh_of(points: PackedVector3Array, ways: PackedVector3Array, corners: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = ways
	arrays[Mesh.ARRAY_INDEX] = corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
