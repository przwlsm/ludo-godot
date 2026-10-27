class_name Showpieces
## The 3D models shown in Showcase3D: a signature pawn with a gold crown on a
## wooden pedestal, and the parts the halls' thrones (ThroneModel) are built
## from. Built from the project's own meshes, smooth and glossy like the rest
## of the game's 3D.

const GOLD := Color("#e0b04a")


static func material(color: Color, roughness := 0.3, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


## A cut gem that glows softly in its own colour.
static func gem(color: Color) -> StandardMaterial3D:
	var m := material(color, 0.08, 0.1)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 0.7
	m.rim_enabled = true
	m.rim = 0.6
	return m


static func add(parent: Node3D, mesh: Mesh, mat: Material, at := Vector3.ZERO, degrees := Vector3.ZERO, scale := Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = mat
	node.position = at
	node.rotation_degrees = degrees
	node.scale = scale
	parent.add_child(node)
	return node


static func cylinder(radius: float, height: float, top := -1.0, sides := 48) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top < 0.0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	return mesh


static func sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return mesh


## A crown with five points and gem tips, `scale` times its usual size, in
## `metal` with `stones` on the tips.
static func crown(scale := 1.0, metal := GOLD, stones := Color("#fff2c4")) -> Node3D:
	var node := Node3D.new()
	node.scale = Vector3.ONE * scale
	var shine := material(metal, 0.25, 0.85)
	add(node, cylinder(0.55, 0.3), shine, Vector3(0, 0.15, 0))
	var tips := gem(stones)
	for i in 5:
		var a := TAU * i / 5.0 + PI / 2.0
		var dir := Vector3(cos(a), 0, sin(a))
		add(node, cylinder(0.12, 0.42, 0.0, 4), shine, dir * 0.48 + Vector3(0, 0.5, 0), Vector3(0, -rad_to_deg(a), 0))
		add(node, sphere(0.08), tips, dir * 0.48 + Vector3(0, 0.74, 0))
	return node


## A signature pawn: a lacquered pawn in `color` wearing a crown, standing on
## a two-tier wooden pedestal (with a nameplate initial, if `initial` is set).
static func pawn_on_pedestal(color: Color, initial := "R") -> Node3D:
	var root := Node3D.new()
	var wood := material(Color("#c9a26a"), 0.45)
	add(root, cylinder(1.05, 0.22, 1.0, 64), wood, Vector3(0, 0.11, 0))
	add(root, cylinder(0.92, 0.12, -1.0, 64), material(Color("#d9b47c"), 0.4), Vector3(0, 0.28, 0))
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
	add(root, Meshes3D.pawn(), lacquer, Vector3(0, 0.34, 0), Vector3.ZERO, Vector3.ONE * 2.2)
	var top := crown(0.3)
	top.position = Vector3(0, 0.34 + 0.89 * 2.2 - 0.06, 0)
	root.add_child(top)
	return root
