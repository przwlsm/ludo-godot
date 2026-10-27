class_name ThroneModel
## A hall's throne in 3D, built in that hall's style (ThroneStyles): a round
## stepped dais with a trim band, a tall arched back in velvet framed by
## posts and finials, a gold medallion and glowing gems, a cushioned seat
## with arms, and the hall's own crest: leaves, amber orbs, a silver crown,
## battlements, twin spires, a royal crown, angel wings with a halo, or a
## golden sunburst. Foot at the origin, about five units tall at most.

static func build(hall_id: String) -> Node3D:
	var style := ThroneStyles.of(hall_id)
	var metal: float = style.metal
	var root := Node3D.new()
	var frame := Showpieces.material(Color(style.frame), 0.6 if metal == 0.0 else 0.26, metal)
	if hall_id == "legends":
		frame.roughness = 0.12
		frame.clearcoat_enabled = true
		frame.clearcoat = 1.0
	var trim := Showpieces.material(Color(style.trim), 0.5 if metal == 0.0 else 0.22, 0.0 if metal == 0.0 else 0.85)
	var velvet := Showpieces.material(Color(style.velvet), 0.78)
	velvet.rim_enabled = true
	velvet.rim = 0.45
	velvet.rim_tint = 0.6
	var stone := Color(style.dais)
	var stones := Showpieces.gem(Color(style.gem))

	# The dais: two steps and a trim band.
	Showpieces.add(root, Showpieces.cylinder(1.9, 0.18, 1.8, 64), Showpieces.material(stone, 0.55), Vector3(0, 0.09, 0))
	Showpieces.add(root, Showpieces.cylinder(1.53, 0.05, -1.0, 64), trim, Vector3(0, 0.2, 0))
	Showpieces.add(root, Showpieces.cylinder(1.5, 0.16, 1.42, 64), Showpieces.material(stone.lightened(0.12), 0.5), Vector3(0, 0.3, 0))

	# The back: an arch in the frame with a velvet inset, posts and finials.
	Showpieces.add(root, Meshes3D.rounded_box(Vector3(1.6, 2.2, 0.26), 0.12), frame, Vector3(0, 1.75, -0.45))
	Showpieces.add(root, Showpieces.cylinder(0.8, 0.26, -1.0, 48), frame, Vector3(0, 2.85, -0.45), Vector3(90, 0, 0))
	Showpieces.add(root, Meshes3D.rounded_box(Vector3(1.3, 1.9, 0.1), 0.08), velvet, Vector3(0, 1.75, -0.3))
	Showpieces.add(root, Showpieces.cylinder(0.65, 0.1, -1.0, 48), velvet, Vector3(0, 2.7, -0.3), Vector3(90, 0, 0))
	for side in [-1.0, 1.0]:
		Showpieces.add(root, Showpieces.cylinder(0.09, 2.1), trim, Vector3(side * 0.82, 1.8, -0.3))
		Showpieces.add(root, Showpieces.sphere(0.14), stones if style.crest == "orbs" else trim, Vector3(side * 0.82, 2.92, -0.3))
		Showpieces.add(root, Showpieces.sphere(0.07), stones, Vector3(side * 0.42, 2.62, -0.24))
	Showpieces.add(root, Showpieces.sphere(0.13), stones, Vector3(0, 2.78, -0.22))
	# The medallion on the velvet: a trim disc set with the hall's gem.
	Showpieces.add(root, Showpieces.cylinder(0.32, 0.06), trim, Vector3(0, 1.95, -0.23), Vector3(90, 0, 0))
	Showpieces.add(root, Showpieces.cylinder(0.24, 0.07), velvet, Vector3(0, 1.95, -0.21), Vector3(90, 0, 0))
	Showpieces.add(root, Showpieces.sphere(0.17), stones, Vector3(0, 1.95, -0.16), Vector3.ZERO, Vector3(1, 1, 0.6))

	# The seat and arms.
	Showpieces.add(root, Meshes3D.rounded_box(Vector3(1.7, 0.42, 1.2), 0.12), frame, Vector3(0, 0.6, 0.05))
	Showpieces.add(root, Meshes3D.rounded_box(Vector3(1.4, 0.2, 1.0), 0.09), velvet, Vector3(0, 0.87, 0.08))
	Showpieces.add(root, Meshes3D.rounded_box(Vector3(1.74, 0.06, 0.06), 0.03), trim, Vector3(0, 0.62, 0.66))
	for side in [-1.0, 1.0]:
		Showpieces.add(root, Meshes3D.rounded_box(Vector3(0.3, 0.75, 1.1), 0.12), frame, Vector3(side * 0.88, 1.1, 0.05))
		Showpieces.add(root, Meshes3D.rounded_box(Vector3(0.22, 0.12, 0.95), 0.05), velvet, Vector3(side * 0.88, 1.5, 0.05))
		Showpieces.add(root, Showpieces.sphere(0.14), trim, Vector3(side * 0.88, 1.47, 0.62))
		Showpieces.add(root, Showpieces.sphere(0.12), trim, Vector3(side * 0.75, 0.42, 0.6))

	_crest(root, style, frame, trim, velvet, stones)
	return root


## What crowns the throne's back, one per hall. The arch tops out at y 3.65.
static func _crest(root: Node3D, style: Dictionary, frame: Material, trim: Material, velvet: Material, stones: Material) -> void:
	match style.crest:
		"leaves":
			var leaf := Showpieces.material(Color(style.velvet).lightened(0.15), 0.5)
			for spec in [[0.0, 3.98, 0.0, 1.0], [-0.34, 3.86, 38.0, 0.85], [0.34, 3.86, -38.0, 0.85]]:
				Showpieces.add(root, Showpieces.sphere(0.5), leaf, Vector3(spec[0], spec[1], -0.45), Vector3(0, 0, spec[2]), Vector3(0.36, 0.9 * spec[3], 0.12))
			Showpieces.add(root, Showpieces.sphere(0.15), trim, Vector3(0, 3.66, -0.4))
		"orbs":
			Showpieces.add(root, Showpieces.cylinder(0.06, 0.32), trim, Vector3(0, 3.8, -0.45))
			Showpieces.add(root, Showpieces.sphere(0.22), stones, Vector3(0, 4.12, -0.45))
		"crown":
			var top := Showpieces.crown(0.45, Color(style.trim), Color(style.gem))
			top.position = Vector3(0, 3.56, -0.45)
			root.add_child(top)
		"battlements":
			for k in 5:
				var a := deg_to_rad(20.0 + k * 35.0)
				Showpieces.add(root, Meshes3D.rounded_box(Vector3(0.26, 0.32, 0.34), 0.05), trim, Vector3(cos(a) * 0.88, 2.85 + sin(a) * 0.88, -0.45), Vector3(0, 0, rad_to_deg(a) - 90.0))
			Showpieces.add(root, Showpieces.sphere(0.11), stones, Vector3(0, 3.76, -0.26))
		"spires":
			for side in [-1.0, 1.0]:
				Showpieces.add(root, Showpieces.cylinder(0.15, 1.0), frame, Vector3(side * 0.95, 2.9, -0.45))
				Showpieces.add(root, Showpieces.cylinder(0.2, 0.6, 0.0), velvet, Vector3(side * 0.95, 3.7, -0.45))
				Showpieces.add(root, Showpieces.sphere(0.07), stones, Vector3(side * 0.95, 4.03, -0.45))
			Showpieces.add(root, Showpieces.cylinder(0.22, 0.75, 0.0), velvet, Vector3(0, 4.0, -0.45))
			Showpieces.add(root, Showpieces.sphere(0.08), stones, Vector3(0, 4.4, -0.45))
		"royal":
			var top := Showpieces.crown(0.62, Color(style.trim), Color(style.gem))
			top.position = Vector3(0, 3.5, -0.45)
			root.add_child(top)
		"wings":
			var feather := Showpieces.material(Color(style.frame), 0.3, 0.3)
			feather.rim_enabled = true
			feather.rim = 0.7
			for side in [-1.0, 1.0]:
				for k in 4:
					var tilt := deg_to_rad(28.0 + k * 19.0)
					var length := 1.45 - k * 0.17
					var dir := Vector2(side * sin(tilt), cos(tilt))
					var at := Vector2(side * 0.7, 2.3) + dir * length * 0.5
					Showpieces.add(root, Showpieces.sphere(0.5), feather, Vector3(at.x, at.y, -0.6 - k * 0.03), Vector3(0, 0, -side * rad_to_deg(tilt)), Vector3(0.32, length, 0.08))
			var halo := TorusMesh.new()
			halo.inner_radius = 0.42
			halo.outer_radius = 0.5
			Showpieces.add(root, halo, stones, Vector3(0, 4.05, -0.45), Vector3(16, 0, 0))
		"sunburst":
			for k in 10:
				var a := deg_to_rad(9.0 + k * 18.0)
				var length := 1.35 if k % 2 == 0 else 0.95
				var dir := Vector3(cos(a), sin(a), 0)
				Showpieces.add(root, Showpieces.cylinder(0.09, length, 0.0, 6), trim, Vector3(0, 2.85, -0.62) + dir * (0.82 + length * 0.5), Vector3(0, 0, rad_to_deg(a) - 90.0))
			var top := Showpieces.crown(0.6, Color(style.trim), Color(style.gem))
			top.position = Vector3(0, 3.5, -0.45)
			root.add_child(top)
