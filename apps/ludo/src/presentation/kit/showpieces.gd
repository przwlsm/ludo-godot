class_name Showpieces
## The 3D models shown in Showcase3D: a signature pawn with a gold crown on a
## wooden pedestal, and a hall's throne. Built from the project's own meshes,
## smooth and glossy like the rest of the game's 3D.

const GOLD := Color("#e0b04a")


static func material(color: Color, roughness := 0.3, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


static func _add(parent: Node3D, mesh: Mesh, mat: Material, at := Vector3.ZERO, degrees := Vector3.ZERO, scale := Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.rotation_degrees = degrees
	node.scale = scale
	parent.add_child(node)
	return node


static func _cylinder(radius: float, height: float, top := -1.0, sides := 48) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top < 0.0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	return mesh


static func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return mesh


## A gold crown with five points and gem tips, `scale` times its usual size.
static func crown(scale := 1.0) -> Node3D:
	var node := Node3D.new()
	node.scale = Vector3.ONE * scale
	var gold := material(GOLD, 0.25, 0.85)
	_add(node, _cylinder(0.55, 0.3), gold, Vector3(0, 0.15, 0))
	for i in 5:
		var a := TAU * i / 5.0 + PI / 2.0
		var dir := Vector3(cos(a), 0, sin(a))
		_add(node, _cylinder(0.12, 0.42, 0.0, 4), gold, dir * 0.48 + Vector3(0, 0.5, 0), Vector3(0, -rad_to_deg(a), 0))
		_add(node, _sphere(0.08), material(Color("#fff2c4"), 0.15, 0.2), dir * 0.48 + Vector3(0, 0.74, 0))
	return node


## A signature pawn: a lacquered pawn in `color` wearing a crown, standing on
## a two-tier wooden pedestal (with a nameplate initial, if `initial` is set).
static func pawn_on_pedestal(color: Color, initial := "R") -> Node3D:
	var root := Node3D.new()
	var wood := material(Color("#c9a26a"), 0.45)
	_add(root, _cylinder(1.05, 0.22, 1.0, 64), wood, Vector3(0, 0.11, 0))
	_add(root, _cylinder(0.92, 0.12, -1.0, 64), material(Color("#d9b47c"), 0.4), Vector3(0, 0.28, 0))
	if initial != "":
		var plate := Label3D.new()
		plate.text = initial
		plate.font = UiTheme.display_font()
		plate.font_size = 96
		plate.pixel_size = 0.0035
		plate.modulate = Color("#6b4a24")
		plate.position = Vector3(0, 0.12, 1.06)
		root.add_child(plate)
	var lacquer := material(color, 0.14, 0.05)
	lacquer.clearcoat_enabled = true
	lacquer.clearcoat = 0.9
	lacquer.rim_enabled = true
	lacquer.rim = 0.3
	_add(root, Meshes3D.pawn(), lacquer, Vector3(0, 0.34, 0), Vector3.ZERO, Vector3.ONE * 2.2)
	var top := crown(0.3)
	top.position = Vector3(0, 0.34 + 0.89 * 2.2 - 0.06, 0)
	root.add_child(top)
	return root


## A hall's throne in the design's look: a tall arched back in emerald velvet
## framed in gold with the Royal Road "R", gold arms, a velvet seat and a
## round stepped dais. Unwon thrones are a dim stone silhouette.
static func throne(won := true, velvet := Color("#2f6b4a")) -> Node3D:
	var root := Node3D.new()
	var gold := material(GOLD, 0.28, 0.8) if won else material(Color("#5a6a60"), 0.8)
	var cloth := material(velvet, 0.75) if won else material(Color("#3a4a42"), 0.85)
	var stone := material(Color("#2a4a38"), 0.6)
	_add(root, _cylinder(1.9, 0.18, 1.8, 64), stone, Vector3(0, 0.09, 0))
	_add(root, _cylinder(1.5, 0.16, 1.42, 64), material(Color("#335a45"), 0.55), Vector3(0, 0.26, 0))
	# The back: a gold arch with velvet inset.
	_add(root, Meshes3D.rounded_box(Vector3(1.6, 2.2, 0.26), 0.12), gold, Vector3(0, 1.75, -0.45))
	_add(root, _cylinder(0.8, 0.26, -1.0, 48), gold, Vector3(0, 2.85, -0.45), Vector3(90, 0, 0))
	_add(root, Meshes3D.rounded_box(Vector3(1.3, 1.9, 0.1), 0.08), cloth, Vector3(0, 1.75, -0.3))
	_add(root, _cylinder(0.65, 0.1, -1.0, 48), cloth, Vector3(0, 2.7, -0.3), Vector3(90, 0, 0))
	if won:
		var letter := Label3D.new()
		letter.text = "R"
		letter.font = UiTheme.display_font()
		letter.font_size = 160
		letter.pixel_size = 0.0052
		letter.modulate = Color("#f2c864")
		letter.outline_modulate = Color("#8a6420")
		letter.outline_size = 18
		letter.position = Vector3(0, 2.1, -0.24)
		root.add_child(letter)
		for side in [-1.0, 1.0]:
			_add(root, _sphere(0.08), material(Color("#fff2c4"), 0.15, 0.3), Vector3(side * 0.46, 2.65, -0.24))
		var top := crown(0.42)
		top.position = Vector3(0, 3.5, -0.45)
		root.add_child(top)
	# Seat and arms.
	_add(root, Meshes3D.rounded_box(Vector3(1.7, 0.42, 1.2), 0.12), gold, Vector3(0, 0.55, 0.05))
	_add(root, Meshes3D.rounded_box(Vector3(1.4, 0.2, 1.0), 0.09), cloth, Vector3(0, 0.82, 0.08))
	for side in [-1.0, 1.0]:
		_add(root, Meshes3D.rounded_box(Vector3(0.3, 0.75, 1.1), 0.12), gold, Vector3(side * 0.88, 1.05, 0.05))
		_add(root, Meshes3D.rounded_box(Vector3(0.22, 0.12, 0.95), 0.05), cloth, Vector3(side * 0.88, 1.45, 0.05))
	return root
