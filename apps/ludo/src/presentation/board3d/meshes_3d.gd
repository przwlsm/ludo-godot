class_name Meshes3D
## Procedural meshes for the 3D board, built once and shared: rounded tiles and
## slabs, a turned pawn, an extruded star, wedges, a crystal, and the jagged
## underside of a floating island.

static var _cache := {}


## A box with rounded edges: a divided box whose vertices are pulled onto a
## rounded box, with smooth normals. `size` is the full size.
static func rounded_box(size: Vector3, radius: float) -> ArrayMesh:
	var key := "box:%s:%s" % [size, radius]
	if _cache.has(key):
		return _cache[key]
	var box := BoxMesh.new()
	box.size = size
	box.subdivide_width = clampi(int(size.x / radius * 2.0), 4, 24)
	box.subdivide_height = clampi(int(size.y / radius * 2.0), 2, 12)
	box.subdivide_depth = clampi(int(size.z / radius * 2.0), 4, 24)
	var arrays := box.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var inner := size / 2.0 - Vector3.ONE * radius
	for i in vertices.size():
		var p := vertices[i]
		var core := p.clamp(-inner, inner)
		var n := (p - core).normalized()
		vertices[i] = core + n * radius
		normals[i] = n
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_cache[key] = mesh
	return mesh


## A mesh turned around the Y axis from a profile of (radius, height) points.
static func lathe(key: String, profile: PackedVector2Array, segments := 36) -> ArrayMesh:
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in profile.size() - 1:
		var a := profile[i]
		var b := profile[i + 1]
		for s in segments:
			var t0 := TAU * s / segments
			var t1 := TAU * (s + 1) / segments
			var p00 := Vector3(cos(t0) * a.x, a.y, sin(t0) * a.x)
			var p01 := Vector3(cos(t1) * a.x, a.y, sin(t1) * a.x)
			var p10 := Vector3(cos(t0) * b.x, b.y, sin(t0) * b.x)
			var p11 := Vector3(cos(t1) * b.x, b.y, sin(t1) * b.x)
			_face(st, p00, p10, p11)
			_face(st, p00, p11, p01)
	st.index()
	st.generate_normals()
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


## A classic Ludo pawn: a wide foot, a waisted body, a collar and a round head.
static func pawn() -> ArrayMesh:
	var profile := PackedVector2Array()
	var points := [
		[0.0, 0.0], [0.33, 0.0], [0.35, 0.03], [0.34, 0.08], [0.27, 0.12], [0.2, 0.16],
		[0.16, 0.24], [0.13, 0.36], [0.115, 0.46], [0.2, 0.5], [0.205, 0.53], [0.13, 0.56],
	]
	for p in points:
		profile.append(Vector2(p[0], p[1]))
	# The head: a sphere on top of the collar.
	for i in range(1, 13):
		var a := -PI / 2.0 + PI * i / 12.0
		profile.append(Vector2(cos(a) * 0.17, 0.72 + sin(a) * 0.17))
	return lathe("pawn", profile)


## A flat star lying in the XZ plane, `height` thick, with crisp edges.
static func star(outer := 0.32, inner_ratio := 0.45, height := 0.05) -> ArrayMesh:
	var key := "star:%s:%s:%s" % [outer, inner_ratio, height]
	if _cache.has(key):
		return _cache[key]
	var ring: Array[Vector3] = []
	for i in 10:
		var r := outer if i % 2 == 0 else outer * inner_ratio
		var a := -PI / 2.0 + i * PI / 5.0
		ring.append(Vector3(cos(a) * r, 0, sin(a) * r))
	var mesh := _prism(ring, height)
	_cache[key] = mesh
	return mesh


## A triangular prism over three points in the XZ plane.
static func wedge(a: Vector3, b: Vector3, c: Vector3, height: float) -> ArrayMesh:
	var ring: Array[Vector3] = [a, b, c]
	return _prism(ring, height)


## An extruded convex outline (in XZ) with flat normals: top, bottom and sides.
static func _prism(ring: Array[Vector3], height: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var center := Vector3.ZERO
	for p in ring:
		center += p
	center /= ring.size()
	var up := Vector3(0, height, 0)
	for i in ring.size():
		var p := ring[i]
		var q := ring[(i + 1) % ring.size()]
		# Top and bottom fans, wound so their faces point up and down.
		_face(st, center + up, q + up, p + up)
		_face(st, center, p, q)
		# The side quad.
		_face(st, p, p + up, q + up)
		_face(st, p, q + up, q)
	st.generate_normals()
	return st.commit()


## A tall eight-sided crystal, pointed at both ends.
static func crystal(radius := 0.35, height := 1.2) -> ArrayMesh:
	var profile := PackedVector2Array([Vector2(0, 0), Vector2(radius, height * 0.35), Vector2(radius * 0.9, height * 0.62), Vector2(0, height)])
	var key := "crystal:%s:%s" % [radius, height]
	if _cache.has(key):
		return _cache[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var sides := 8
	for i in profile.size() - 1:
		for s in sides:
			var t0 := TAU * s / sides
			var t1 := TAU * (s + 1) / sides
			var a := profile[i]
			var b := profile[i + 1]
			_face(st, Vector3(cos(t0) * a.x, a.y, sin(t0) * a.x), Vector3(cos(t0) * b.x, b.y, sin(t0) * b.x), Vector3(cos(t1) * b.x, b.y, sin(t1) * b.x))
			_face(st, Vector3(cos(t0) * a.x, a.y, sin(t0) * a.x), Vector3(cos(t1) * b.x, b.y, sin(t1) * b.x), Vector3(cos(t1) * a.x, a.y, sin(t1) * a.x))
	st.generate_normals()
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


## The rocky underside of a floating island: a rounded-square rim at y = 0 that
## narrows, jagged, to a point `depth` below. Low-poly, flat shaded.
static func island(half: float, depth: float, seed_value := 7) -> ArrayMesh:
	var key := "island:%s:%s:%s" % [half, depth, seed_value]
	if _cache.has(key):
		return _cache[key]
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = 0.9
	var sides := 44
	var levels := [[0.0, 1.0], [0.18, 0.97], [0.38, 0.86], [0.58, 0.66], [0.78, 0.4], [0.92, 0.16]]
	var rings := []
	for level in levels:
		var ring := []
		for s in sides:
			var a := TAU * s / sides
			var dir := Vector2(cos(a), sin(a))
			# A rounded square: far reach along the axes, softened at the corners.
			var square := 1.0 / pow(pow(absf(dir.x), 4.0) + pow(absf(dir.y), 4.0), 0.25)
			var jag: float = 1.0 + 0.12 * noise.get_noise_2d(s * 3.1, level[0] * 9.0) * (0.3 + level[0])
			var r: float = half * square * level[1] * jag
			var y: float = -depth * level[0] * (1.0 + 0.08 * noise.get_noise_2d(s * 1.7, 40.0))
			ring.append(Vector3(dir.x * r, y, dir.y * r))
		rings.append(ring)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for l in rings.size() - 1:
		for s in sides:
			var a: Vector3 = rings[l][s]
			var b: Vector3 = rings[l][(s + 1) % sides]
			var c: Vector3 = rings[l + 1][s]
			var d: Vector3 = rings[l + 1][(s + 1) % sides]
			_face(st, a, b, c)
			_face(st, b, d, c)
	var tip := Vector3(0, -depth * 1.05, 0)
	var last: Array = rings[rings.size() - 1]
	for s in sides:
		_face(st, last[s], last[(s + 1) % sides], tip)
	st.generate_normals()
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh


## Adds one triangle given counter-clockwise (seen from outside). Godot treats
## clockwise triangles as front faces, so the order is reversed here, once.
static func _face(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)


## The flat top of a floating island: a rounded square slab, `thickness` deep,
## matching the rim of island().
static func island_top(half: float, thickness: float) -> ArrayMesh:
	var key := "island_top:%s:%s" % [half, thickness]
	if _cache.has(key):
		return _cache[key]
	var ring: Array[Vector3] = []
	var sides := 48
	for s in sides:
		var a := TAU * s / sides
		var dir := Vector2(cos(a), sin(a))
		var square := 1.0 / pow(pow(absf(dir.x), 4.0) + pow(absf(dir.y), 4.0), 0.25)
		ring.append(Vector3(dir.x, 0, dir.y) * half * square)
	var mesh := _prism(ring, thickness)
	_cache[key] = mesh
	return mesh


## A gabled roof: a triangular prism `width` across, `height` to the ridge,
## `depth` along the ridge, standing on y = 0.
static func gable(width: float, depth: float, height: float) -> ArrayMesh:
	var key := "gable:%s:%s:%s" % [width, depth, height]
	if _cache.has(key):
		return _cache[key]
	var w := width / 2.0
	var d := depth / 2.0
	var af := Vector3(-w, 0, d)
	var bf := Vector3(w, 0, d)
	var cf := Vector3(0, height, d)
	var ab := Vector3(-w, 0, -d)
	var bb := Vector3(w, 0, -d)
	var cb := Vector3(0, height, -d)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	_face(st, af, bf, cf)
	_face(st, ab, cb, bb)
	_face(st, af, cf, cb)
	_face(st, af, cb, ab)
	_face(st, bf, bb, cb)
	_face(st, bf, cb, cf)
	_face(st, af, ab, bb)
	_face(st, af, bb, bf)
	st.generate_normals()
	var mesh := st.commit()
	_cache[key] = mesh
	return mesh
