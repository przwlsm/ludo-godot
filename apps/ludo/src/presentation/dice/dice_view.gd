class_name DiceView
extends SubViewportContainer
## A real 3D dice rendered into the UI: a rounded cube with inset pips, lit, with
## a soft contact shadow. Press and hold to shake it in your hand; let go to
## throw. roll_to(value) throws it so it tumbles, bounces three times, rocks and
## settles with `value` on top. The rules pick the number first; the animation
## only shows it.

signal grabbed
signal pressed
## The dice hit the board; `strength` is 0 to 1.
signal bounced(strength: float)

const PIP_RADIUS := 0.082
const CORNER := 0.13
const FLOOR := -0.5

## Face values and the axis each one points along on the cube. Opposite faces
## add up to 7, like a real dice.
const FACES := {
	1: {"normal": Vector3.UP, "u": Vector3.RIGHT, "v": Vector3.BACK},
	6: {"normal": Vector3.DOWN, "u": Vector3.RIGHT, "v": Vector3.BACK},
	2: {"normal": Vector3.BACK, "u": Vector3.RIGHT, "v": Vector3.UP},
	5: {"normal": Vector3.FORWARD, "u": Vector3.RIGHT, "v": Vector3.UP},
	3: {"normal": Vector3.RIGHT, "u": Vector3.BACK, "v": Vector3.UP},
	4: {"normal": Vector3.LEFT, "u": Vector3.BACK, "v": Vector3.UP},
}

## Pip positions on a face, in face coordinates.
const PIPS := {
	1: [Vector2(0, 0)],
	2: [Vector2(-0.25, -0.25), Vector2(0.25, 0.25)],
	3: [Vector2(-0.25, -0.25), Vector2(0, 0), Vector2(0.25, 0.25)],
	4: [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)],
	5: [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(0, 0), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)],
	6: [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(-0.25, 0), Vector2(0.25, 0), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)],
}

static var _cube_mesh: ArrayMesh

var interactive := false:
	set(value):
		interactive = value
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if value else Control.CURSOR_ARROW
		if not value:
			_holding = false
## Turns slowly on its own, for decoration.
var showcase := false
var skin := Cosmetics.DEFAULT_DICE:
	set(value):
		skin = value
		_paint()
## A themed dice instead of the skin: "clockwork" is a riveted brass and
## copper cube with a glowing nixie-tube number on every face; "pearl" is a
## glowing aquamarine stone with pearls set in gold for pips. Set before the
## dice enters the tree.
var style := ""

var _dice: Node3D
var _shadow: MeshInstance3D
var _shadow_material: StandardMaterial3D
var _body := StandardMaterial3D.new()
var _ink := StandardMaterial3D.new()
var _one := StandardMaterial3D.new()
var _holding := false
var _rolling := false
var _time := 0.0
var _rest := Quaternion.IDENTITY
var _room := 1.0


## `p_size` is how big the dice looks; `room` makes the view larger around it
## (1.5 is half again) so a high throw stays in the picture.
func _init(p_size := 150.0, room := 1.0) -> void:
	_room = room
	custom_minimum_size = Vector2(p_size, p_size) * room


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP

	var viewport := SubViewport.new()
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)

	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.95, 0.93, 1.0)
	environment.ambient_light_energy = 0.5
	var world := WorldEnvironment.new()
	world.environment = environment
	viewport.add_child(world)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-58, 28, 0)
	key.light_energy = 1.15
	viewport.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-25, -150, 0)
	fill.light_energy = 0.35
	fill.light_color = Color(0.75, 0.8, 1.0)
	viewport.add_child(fill)

	var camera := Camera3D.new()
	# A wider view for extra room keeps the dice the same size on screen.
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(17.0)) * _room))
	viewport.add_child(camera)
	camera.look_at_from_position(Vector3(0, 3.8, 2.55), Vector3(0, 0.2, 0))

	_shadow = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.9, 1.9)
	_shadow.mesh = quad
	_shadow.rotation_degrees = Vector3(-90, 0, 0)
	_shadow.position = Vector3(0, FLOOR + 0.002, 0)
	_shadow_material = StandardMaterial3D.new()
	_shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shadow_material.albedo_texture = Textures.soft()
	_shadow_material.albedo_color = Color(0, 0, 0, 0.55)
	_shadow.material_override = _shadow_material
	viewport.add_child(_shadow)

	match style:
		"clockwork":
			_dice = _build_clockwork()
		"pearl":
			_dice = _build_pearl()
		_:
			_dice = _build_dice()
	viewport.add_child(_dice)
	_rest = Quaternion(_face_up_basis(6, 0.35))
	_dice.quaternion = _rest
	_paint()


## Throws the dice and lands it showing `value`. Await it to know when it stops.
func roll_to(value: int) -> void:
	_holding = false
	_rolling = true
	var target := Quaternion(_face_up_basis(value, randf_range(-0.45, 0.45)))
	# Each segment is one flight between bounces: duration, height, spin.
	var segments := [
		{"time": 0.42, "height": 1.25, "spin": TAU * 2.1},
		{"time": 0.25, "height": 0.45, "spin": TAU * 0.85},
		{"time": 0.16, "height": 0.14, "spin": PI * 0.5},
		{"time": 0.12, "height": 0.0, "spin": PI * 0.14},
	]
	var strengths := [1.0, 0.6, 0.3, 0.0]
	# Work backwards from the final face so every flight ends exactly where the
	# next begins: one continuous tumble.
	var end := target
	for k in range(segments.size() - 1, -1, -1):
		var axis := Vector3(randf_range(-1, 1), randf_range(-0.25, 0.25), randf_range(-1, 1)).normalized()
		segments[k].axis = axis
		segments[k].end = end
		end = Quaternion(axis, segments[k].spin) * end
	var spots := [
		_dice.position * Vector3(1, 0, 1),
		Vector3(randf_range(-0.35, 0.35), 0, randf_range(-0.15, 0.2)),
		Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.12, 0.12)),
		Vector3(randf_range(-0.06, 0.06), 0, 0),
		Vector3.ZERO,
	]
	var begin := _dice.quaternion
	for k in segments.size():
		var segment: Dictionary = segments[k]
		var from: Vector3 = spots[k]
		var to: Vector3 = spots[k + 1]
		var start_height := _dice.position.y if k == 0 else 0.0
		var tween := create_tween()
		tween.tween_method(func(s: float) -> void:
			var q: Quaternion = Quaternion(segment.axis, segment.spin * (1.0 - s)) * segment.end
			if k == 0:
				q = begin.slerp(q, minf(1.0, s * 3.0))
			_dice.quaternion = q
			var flight: float = 4.0 * segment.height * s * (1.0 - s) + start_height * (1.0 - s)
			_dice.position = from.lerp(to, s) + Vector3(0, flight, 0)
		, 0.0, 1.0, segment.time)
		await tween.finished
		if not is_inside_tree():
			return
		if strengths[k] > 0.0:
			bounced.emit(strengths[k])
	_dice.quaternion = target
	_dice.position = Vector3.ZERO
	_rest = target
	_rolling = false


func _process(delta: float) -> void:
	_time += delta
	if _dice == null or _rolling:
		_update_shadow()
		return
	if _holding:
		# Shaken in a cupped hand: lifted, jittering and turning.
		var lifted := Vector3(randf_range(-0.07, 0.07), 0.45 + randf_range(-0.05, 0.05), randf_range(-0.05, 0.05))
		_dice.position = _dice.position.lerp(lifted, minf(1.0, delta * 18.0))
		_dice.quaternion = Quaternion(Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5).normalized(), randf_range(4.0, 9.0) * delta) * _dice.quaternion
	elif showcase:
		_dice.quaternion = Quaternion(Vector3(0.3, 1, 0.15).normalized(), delta * 0.8) * _dice.quaternion
		_dice.position = Vector3(0, 0.25 + 0.12 * sin(_time * 2.0), 0)
	elif interactive:
		# Waiting to be thrown: a gentle hop and sway that invites a tap.
		var hop := absf(sin(_time * 3.4)) * 0.16
		_dice.position = Vector3(0, hop, 0)
		_dice.quaternion = Quaternion(Vector3.UP, 0.18 * sin(_time * 1.7)) * _rest
	else:
		_dice.position = _dice.position.lerp(Vector3.ZERO, minf(1.0, delta * 10.0))
		_dice.quaternion = _dice.quaternion.slerp(_rest, minf(1.0, delta * 10.0))
	_update_shadow()


func _update_shadow() -> void:
	if _dice == null:
		return
	var height := clampf((_dice.position.y) / 1.3, 0.0, 1.0)
	_shadow.position = Vector3(_dice.position.x, FLOOR + 0.002, _dice.position.z)
	_shadow.scale = Vector3.ONE * (1.0 - 0.35 * height)
	_shadow_material.albedo_color = Color(0, 0, 0, 0.6 - 0.35 * height)


## Only the dice itself takes taps, not the empty room around it.
func _has_point(point: Vector2) -> bool:
	return point.distance_to(size / 2.0) < size.x / _room * 0.42


func _gui_input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if not interactive or tap == null or tap.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if tap.pressed:
		_holding = true
		grabbed.emit()
	elif _holding:
		_holding = false
		pressed.emit()


## Throws without a hold, e.g. after a shake of the phone.
func throw() -> void:
	if interactive:
		_holding = false
		pressed.emit()


## Shakes the dice as if in a hand, for the computer's turn; stop with let_go().
func hold() -> void:
	_holding = true


func let_go() -> void:
	_holding = false


## Rotation that puts `value` on top, turned `yaw` radians around the vertical.
func _face_up_basis(value: int, yaw: float) -> Basis:
	var face_up: Basis
	match value:
		1: face_up = Basis()
		6: face_up = Basis(Vector3.RIGHT, PI)
		2: face_up = Basis(Vector3.RIGHT, -PI / 2)
		5: face_up = Basis(Vector3.RIGHT, PI / 2)
		3: face_up = Basis(Vector3.BACK, PI / 2)
		_: face_up = Basis(Vector3.BACK, -PI / 2)
	return Basis(Vector3.UP, yaw) * face_up


func _paint() -> void:
	_body.albedo_color = DiceSkins.face(skin)
	_body.roughness = DiceSkins.roughness(skin)
	_body.metallic = DiceSkins.metallic(skin)
	_body.metallic_specular = 0.7
	var see_through := DiceSkins.glass(skin)
	_body.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if see_through else BaseMaterial3D.TRANSPARENCY_DISABLED
	_body.albedo_color.a = 0.62 if see_through else 1.0
	_body.rim_enabled = see_through
	_body.rim = 0.8
	_body.emission_enabled = see_through
	_body.emission = DiceSkins.face(skin).darkened(0.5)
	_ink.emission_enabled = see_through
	_ink.emission = DiceSkins.pip(skin)
	_one.emission_enabled = see_through
	_one.emission = DiceSkins.one(skin)
	_ink.albedo_color = DiceSkins.pip(skin)
	_ink.roughness = 0.7
	_one.albedo_color = DiceSkins.one(skin)
	_one.roughness = 0.7


func _build_dice() -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = rounded_cube()
	body.material_override = _body
	root.add_child(body)

	var pip_mesh := CylinderMesh.new()
	pip_mesh.top_radius = PIP_RADIUS
	pip_mesh.bottom_radius = PIP_RADIUS * 0.8
	pip_mesh.height = 0.03
	pip_mesh.radial_segments = 24
	pip_mesh.rings = 1
	for value: int in FACES:
		var face: Dictionary = FACES[value]
		var normal: Vector3 = face.normal
		var u: Vector3 = face.u
		var v: Vector3 = face.v
		var basis := Basis(u, normal, u.cross(normal))
		for spot: Vector2 in PIPS[value]:
			var pip := MeshInstance3D.new()
			pip.mesh = pip_mesh
			pip.material_override = _one if value == 1 else _ink
			pip.transform = Transform3D(basis, normal * 0.497 + u * spot.x + v * spot.y)
			root.add_child(pip)
	return root


## The clockwork dice: an aged copper cube; on each face a riveted brass frame
## around a dark filigree window with a turning gear behind, and the face's
## number glowing amber like a nixie tube.
func _build_clockwork() -> Node3D:
	var root := Node3D.new()
	var copper := StandardMaterial3D.new()
	# Mostly diffuse: this small view has no sky for full metal to reflect.
	copper.albedo_color = Color("#c27a50")
	copper.metallic = 0.45
	copper.roughness = 0.38
	copper.rim_enabled = true
	copper.rim = 0.4
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color("#e6bd62")
	brass.metallic = 0.5
	brass.roughness = 0.3
	brass.rim_enabled = true
	brass.rim = 0.5
	var window := StandardMaterial3D.new()
	window.albedo_color = Color("#1a120c")
	window.roughness = 0.6
	var body := MeshInstance3D.new()
	body.mesh = rounded_cube()
	body.material_override = copper
	root.add_child(body)
	var frame := BoxMesh.new()
	frame.size = Vector3(0.86, 0.04, 0.86)
	var hole := BoxMesh.new()
	hole.size = Vector3(0.66, 0.05, 0.66)
	var rivet := SphereMesh.new()
	rivet.radius = 0.026
	rivet.height = 0.052
	var gear := CylinderMesh.new()
	gear.top_radius = 0.22
	gear.bottom_radius = 0.22
	gear.height = 0.01
	gear.radial_segments = 12
	for value: int in FACES:
		var face: Dictionary = FACES[value]
		var normal: Vector3 = face.normal
		var u: Vector3 = face.u
		var v: Vector3 = face.v
		var basis := Basis(u, normal, u.cross(normal))
		_part(root, frame, brass, Transform3D(basis, normal * 0.49))
		_part(root, hole, window, Transform3D(basis, normal * 0.495))
		_part(root, gear, brass, Transform3D(basis, normal * 0.512))
		for i in 12:
			var t := float(i % 3 + 1) / 4.0
			var edge: Vector2 = [Vector2(t - 0.5, -0.38), Vector2(0.38, t - 0.5), Vector2(0.5 - t, 0.38), Vector2(-0.38, 0.5 - t)][i / 3]
			_part(root, rivet, brass, Transform3D(basis, normal * 0.51 + u * edge.x + v * edge.y))
		# The glowing number: a soft halo, then the bright digit.
		for layer in 2:
			var digit := Label3D.new()
			digit.text = str(value)
			digit.font = UiTheme.font(500)
			digit.font_size = 120
			digit.pixel_size = 0.0042 if layer == 1 else 0.0048
			digit.outline_size = 0 if layer == 1 else 26
			digit.modulate = Color("#ffcf6a") if layer == 1 else Color(1, 0.5, 0.1, 0.0)
			digit.outline_modulate = Color(1.0, 0.45, 0.05, 0.55)
			digit.shaded = false
			digit.double_sided = false
			# Upright to the player once this face lands on top: the digit's up
			# is whatever this face's landing turn points away from the camera.
			var up_dir := _face_up_basis(value, 0.0).inverse() * Vector3.FORWARD
			digit.transform = Transform3D(Basis(up_dir.cross(normal), up_dir, normal), normal * (0.52 + 0.002 * layer))
			root.add_child(digit)
	return root


## The pearl dice: sea-glass aquamarine glowing softly from inside, each pip a
## pearl in a gold setting, with a gold inlaid border on every face.
func _build_pearl() -> Node3D:
	var root := Node3D.new()
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#2ab7cf")
	glass.roughness = 0.22
	glass.metallic = 0.1
	glass.emission_enabled = true
	glass.emission = Color("#0f6f8a")
	glass.emission_energy_multiplier = 0.8
	glass.rim_enabled = true
	glass.rim = 0.7
	glass.clearcoat_enabled = true
	glass.clearcoat = 1.0
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#e6bd62")
	gold.metallic = 0.6
	gold.roughness = 0.28
	var pearl := StandardMaterial3D.new()
	pearl.albedo_color = Color("#f6ece0")
	pearl.roughness = 0.12
	pearl.clearcoat_enabled = true
	pearl.rim_enabled = true
	pearl.rim = 0.6
	pearl.rim_tint = 0.8
	var body := MeshInstance3D.new()
	body.mesh = rounded_cube()
	body.material_override = glass
	root.add_child(body)
	var setting := TorusMesh.new()
	setting.inner_radius = 0.068
	setting.outer_radius = 0.094
	setting.rings = 24
	setting.ring_segments = 8
	var bead := SphereMesh.new()
	bead.radius = 0.072
	bead.height = 0.1
	var border := TorusMesh.new()
	border.inner_radius = 0.385
	border.outer_radius = 0.4
	border.rings = 4
	border.ring_segments = 4
	for value: int in FACES:
		var face: Dictionary = FACES[value]
		var normal: Vector3 = face.normal
		var u: Vector3 = face.u
		var v: Vector3 = face.v
		var basis := Basis(u, normal, u.cross(normal))
		_part(root, border, gold, Transform3D(basis.rotated(normal, PI / 4.0) * Basis.from_scale(Vector3(1.0, 0.3, 1.0)), normal * 0.5))
		for spot: Vector2 in PIPS[value]:
			var at := normal * 0.5 + u * spot.x + v * spot.y
			_part(root, setting, gold, Transform3D(basis, at))
			_part(root, bead, pearl, Transform3D(basis, at + normal * 0.012))
	return root


func _part(parent: Node3D, shape: Mesh, material: Material, xform: Transform3D) -> void:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = material
	node.transform = xform
	parent.add_child(node)


## A unit cube with rounded edges and corners: a finely divided box whose
## vertices are pulled onto a rounded box, with smooth normals.
static func rounded_cube() -> ArrayMesh:
	if _cube_mesh != null:
		return _cube_mesh
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.subdivide_width = 22
	box.subdivide_height = 22
	box.subdivide_depth = 22
	var arrays := box.get_mesh_arrays()
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var inner := 0.5 - CORNER
	for i in vertices.size():
		var p := vertices[i]
		var core := p.clamp(-Vector3.ONE * inner, Vector3.ONE * inner)
		var n := (p - core).normalized()
		vertices[i] = core + n * CORNER
		normals[i] = n
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	_cube_mesh = ArrayMesh.new()
	_cube_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _cube_mesh
