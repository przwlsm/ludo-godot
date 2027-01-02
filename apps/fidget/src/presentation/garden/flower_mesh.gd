class_name FlowerMesh
extends RefCounted
## Five kinds of flowers, each one mesh: stem, two leaves, heart and bent petals.
## UV.x says what a point belongs to, UV.y how far along it is, UV2 the place
## across a petal and how high its foot is. Centimetres.

const STEM := 0.0
const LEAF := 1.0
const HEART := 2.0
const PETAL := 3.0
const ALONG := 5
const ACROSS := 4

## Rows of petals: how many, length, half width, how steeply they start, how much
## they bend down on the way, how hollow they are, where the widest place is.
const KINDS := [
	{"heart": 0.24, "rows": [[15, 0.80, 0.115, 0.30, 0.45, 0.10, 0.62], [15, 0.72, 0.10, 0.48, 0.50, 0.10, 0.62]]},
	{"heart": 0.17, "rows": [[4, 0.86, 0.42, 0.42, 0.50, 0.30, 0.60], [4, 0.76, 0.38, 0.72, 0.45, 0.34, 0.60]]},
	{"heart": 0.0, "rows": [[3, 1.10, 0.40, 0.95, -0.50, 0.75, 0.45], [3, 1.05, 0.38, 1.10, -0.42, 0.75, 0.45]]},
	{"heart": 0.13, "rows": [[8, 0.88, 0.22, 0.22, -0.30, 0.55, 0.50], [8, 0.78, 0.20, 0.62, -0.25, 0.55, 0.50], [6, 0.60, 0.16, 1.00, -0.20, 0.55, 0.50]]},
	{"heart": 0.15, "rows": [[5, 0.92, 0.33, 0.38, 0.55, 0.22, 0.52], [5, 0.50, 0.15, 0.95, 0.30, 0.40, 0.50]]},
]

var _points := PackedVector3Array()
var _ways := PackedVector3Array()
var _parts := PackedVector2Array()
var _across := PackedVector2Array()
var _corners := PackedInt32Array()


static func of(kind: int) -> ArrayMesh:
	return FlowerMesh.new()._build(KINDS[kind])


func _build(kind: Dictionary) -> ArrayMesh:
	_stem()
	for side in 2:
		_blade(LEAF, Vector3(0.0, 0.35 + 0.5 * side, 0.0), side * 2.6 + 0.5, [0, 1.15, 0.17, 1.05, 0.75, 0.5, 0.42])
	var turn := 0.0
	for row: Array in kind.rows:
		for i: int in row[0]:
			_blade(PETAL, Vector3(0.0, GardenPlan.STEM, 0.0), turn + TAU * (i + 0.06 * sin(i * 5.0)) / row[0], row, 0.05 + kind.heart * 0.55)
		turn += PI / row[0]
	if kind.heart > 0.0:
		_heart(kind.heart)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _ways
	arrays[Mesh.ARRAY_TEX_UV] = _parts
	arrays[Mesh.ARRAY_TEX_UV2] = _across
	arrays[Mesh.ARRAY_INDEX] = _corners
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _stem() -> void:
	const SIDES := 5
	for step in 7:
		var t := step / 6.0
		for i in SIDES + 1:
			var way := Vector2.from_angle(TAU * i / SIDES)
			var wide := lerpf(0.055, 0.04, t)
			_point(Vector3(way.x * wide, GardenPlan.STEM * t, way.y * wide), Vector3(way.x, 0.0, way.y), STEM, t, 0.0, 0.0)
			if step < 6 and i < SIDES:
				_square(_points.size() - 1, 1, SIDES + 1)


## A petal or leaf that starts at `foot`, leans out and bends on its way.
func _blade(part: float, foot: Vector3, turn: float, form: Array, off := 0.0) -> void:
	var spine := PackedVector2Array([Vector2(off, 0.0)])
	var ways := PackedFloat32Array()
	for step in ALONG + 1:
		var t := step / float(ALONG)
		ways.append(form[3] - form[4] * t * 1.6)
		if step > 0:
			spine.append(spine[-1] + Vector2.from_angle((ways[-1] + ways[-2]) * 0.5) * form[1] / ALONG)
	var out := Vector3(cos(turn), 0.0, sin(turn))
	var side := Vector3(-sin(turn), 0.0, cos(turn))
	for step in ALONG + 1:
		var t := step / float(ALONG)
		# Narrow at the foot, widest at form[6], round at the tip.
		var wide: float = form[2] * (pow(sin(PI * pow(clampf(t * 0.93 + 0.05, 0.0, 1.0), log(0.5) / log(form[6]))), 0.75))
		var up := out * -sin(ways[step]) + Vector3.UP * cos(ways[step])
		for i in ACROSS + 1:
			var s := i / float(ACROSS) * 2.0 - 1.0
			var hollow: float = form[5] * s * s * wide
			var at := foot + out * spine[step].x + Vector3.UP * spine[step].y + side * s * wide + up * hollow
			var way: Vector3 = (up - side * s * 2.0 * form[5]).normalized()
			_point(at, way, part, t, s, foot.y)
			if step < ALONG and i < ACROSS:
				_square(_points.size() - 1, 1, ACROSS + 1)


func _heart(wide: float) -> void:
	const SIDES := 12
	for step in 4:
		var t := step / 3.0
		for i in SIDES + 1:
			var way := Vector2.from_angle(TAU * i / SIDES)
			var out := cos(t * PI * 0.5)
			_point(Vector3(way.x * wide * out, GardenPlan.STEM + 0.02 + wide * 0.62 * sin(t * PI * 0.5), way.y * wide * out), Vector3(way.x * out, sin(t * PI * 0.5) + 0.2, way.y * out).normalized(), HEART, t, 0.0, GardenPlan.STEM)
			if step < 3 and i < SIDES:
				_square(_points.size() - 1, 1, SIDES + 1)


func _point(at: Vector3, way: Vector3, part: float, along: float, across: float, foot: float) -> void:
	_points.append(at)
	_ways.append(way)
	_parts.append(Vector2(part, along))
	_across.append(Vector2(across, foot))


func _square(at: int, next: int, row: int) -> void:
	_corners.append_array([at, at + next, at + row, at + next, at + row + next, at + row])
