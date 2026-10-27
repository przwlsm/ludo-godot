extends SceneTree
## Renders the game's 3D art and saves it under assets/art/ (and the Classic
## Table's store photo under assets/store/). Everything is built from the
## project's own meshes (the pawn, rounded boxes, wedges) and lit like a studio
## product shot: smooth lacquered pieces with soft shadows on one solid felt
## colour, nothing else in the frame. It needs a window, so run it without
## --headless:
##   godot --path . -s res://tools/render_art.gd
##   godot --path . -s res://tools/render_art.gd -- mode    (only names containing "mode")
## Pictures render at twice their size and are scaled down for clean edges.

const OUT := "res://assets/art/"
const ICON := 256
const SUPERSAMPLE := 2

## Lacquered wood, cream tiles and soft Ludo colours, like a real board set.
const WOOD := Color("#b98a52")
const CREAM := Color("#fbf6ea")
const LUDO := {"RED": Color("#d0574e"), "GREEN": Color("#4f9a64"), "YELLOW": Color("#e6b33f"), "BLUE": Color("#4a7cad")}
## The portraits' seat colours (eight seats on the big table).
const SEATS := {
	"RED": Color("#d6453b"), "GREEN": Color("#2e9a5a"), "YELLOW": Color("#eab033"), "BLUE": Color("#3b74c4"),
	"PURPLE": Color("#8f66d6"), "ORANGE": Color("#ea7a2c"), "PINK": Color("#e46aa8"), "CYAN": Color("#2bb3cc"),
}
const FELT := Color("#3d8a4f")
## Signature pawn finishes (Cosmetics PAWN ids), for the Pawn Atelier.
const PAWN_FINISHES := {
	"classic-pawn": Color("#cfc6b4"), "ruby-regent": Color("#c43c3c"), "ivory-crown": Color("#efe4cf"),
	"obsidian-king": Color("#2c2b30"), "emerald-crown": Color("#3f9a5f"), "sapphire-crown": Color("#3f78c0"),
	"gold-crown": Color("#d9a443"),
}
## The Sunken Temple's crystal colours.
const REEF := {"red": Color("#ff3d5a"), "blue": Color("#3d8dff"), "yellow": Color("#ffd23a"), "green": Color("#3de07a")}
## Glossy pawns for painted tables, drawn standing on a transparent background.
const PAWNS := {"red": Color("#d8352b"), "blue": Color("#2f7fe0"), "yellow": Color("#f2b022"), "green": Color("#2fa64a")}
## The KayKit hero (CC0) whose portrait stands for each seat.
const HEROES := {
	"RED": "Knight", "GREEN": "Rogue", "YELLOW": "Barbarian", "BLUE": "Mage",
	"PURPLE": "Rogue_Hooded", "ORANGE": "Barbarian", "PINK": "Mage", "CYAN": "Rogue_Hooded",
}
const GOLD := Color("#e0a020")

var _jobs: Array = []
var _filter := ""
var _materials := {}


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_filter = args[0] if args.size() > 0 else ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	_job(OUT + "lobby_hero.jpg", Vector2i(1024, 576), _hero.bind(false))
	_job("res://assets/store/classic-table.jpg", Vector2i(640, 640), _hero.bind(true))
	_job(OUT + "mode_classic.png", Vector2i(ICON, ICON), _mode_classic)
	_job(OUT + "iso_hero_board.png", Vector2i(640, 520), _iso_board.bind("", true))
	_job(OUT + "iso_dice.png", Vector2i(256, 256), _iso_dice)
	for skin in Cosmetics.ids_of(Cosmetics.BOARD):
		_job(OUT + "iso_board_%s.png" % skin, Vector2i(480, 400), _iso_board.bind(skin, false))
	for skin in Cosmetics.ids_of(Cosmetics.DICE):
		_job(OUT + "iso_dice_%s.png" % skin, Vector2i(256, 256), _skin_dice.bind(skin))
	for finish: String in PAWN_FINISHES:
		_job(OUT + "pawn_crown_%s.png" % finish, Vector2i(192, 256), _crowned_pawn.bind(PAWN_FINISHES[finish]))
	_job(OUT + "mode_party.png", Vector2i(ICON, ICON), _mode_party)
	_job(OUT + "mode_team.png", Vector2i(ICON, ICON), _mode_team)
	_job(OUT + "mode_big.png", Vector2i(ICON, ICON), _mode_big)
	for pawn: String in PAWNS:
		_job(OUT + "pawn_%s.png" % pawn, Vector2i(192, 256), _pawn_sprite.bind(PAWNS[pawn]))
		_job(OUT + "clock_%s.png" % pawn, Vector2i(224, 224), _clock_piece.bind(PAWNS[pawn]))
		_job(OUT + "reef_%s.png" % pawn, Vector2i(160, 256), _reef_piece.bind(REEF[pawn]))
	for seat: String in SEATS:
		_job(OUT + "avatar_%s.png" % seat.to_lower(), Vector2i(ICON, ICON), _avatar.bind(seat, false))
	_job(OUT + "avatar_you.png", Vector2i(ICON, ICON), _avatar.bind("RED", true))
	_run.call_deferred()


func _job(path: String, size: Vector2i, build: Callable) -> void:
	_jobs.append([path, size, build])


func _run() -> void:
	for job in _jobs:
		var path: String = job[0]
		if _filter != "" and not path.get_file().contains(_filter):
			continue
		var size: Vector2i = job[1]
		var viewport := SubViewport.new()
		var file := path.get_file()
		viewport.transparent_bg = file.begins_with("pawn_") or file.begins_with("clock_") or file.begins_with("reef_") or file.begins_with("iso_")
		viewport.size = size * SUPERSAMPLE
		viewport.own_world_3d = true
		viewport.msaa_3d = Viewport.MSAA_4X
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(viewport)
		job[2].call(viewport)
		# Let the shadows settle before taking the picture.
		for i in 10:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := viewport.get_texture().get_image()
		image.resize(size.x, size.y, Image.INTERPOLATE_LANCZOS)
		if path.get_file().begins_with("avatar_"):
			_cut_circle(image)
		if path.ends_with(".jpg"):
			image.convert(Image.FORMAT_RGB8)
			image.save_jpg(path, 0.92)
		else:
			image.save_png(path)
		print("rendered ", path)
		viewport.queue_free()
		await process_frame
	quit()


# ---------- the studio ----------

## One solid felt colour to the horizon, a soft warm key light whose shadows
## fall on the felt, a cool fill, and a gentle sky for the gloss to reflect.
## Returns the node to build the scene in, standing on the felt at y = 0.
## `floor` off leaves just the backdrop colour (for portraits, seen side on).
func _studio(viewport: SubViewport, eye: Vector3, target: Vector3, felt: Color, fov := 30.0, floor := true) -> Node3D:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR if viewport.transparent_bg else Environment.BG_COLOR
	environment.background_color = felt
	environment.sky = _sky(Color("#a9b8c8"), Color("#f4f1ea"), felt.darkened(0.4))
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = felt.lerp(Color.WHITE, 0.5)
	environment.ambient_light_energy = 0.3
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = environment
	viewport.add_child(world)
	var key := _light(viewport, Vector3(-58, -38, 0), Color("#fff4e6"), 0.85)
	key.shadow_enabled = true
	key.shadow_blur = 2.5
	key.directional_shadow_max_distance = 60.0
	_light(viewport, Vector3(-30, 150, 0), Color("#dbe6ff"), 0.2)
	var camera := Camera3D.new()
	camera.fov = fov
	viewport.add_child(camera)
	camera.look_at_from_position(eye, target)
	if floor:
		# The floor is darkened by what the lights add, so it meets the
		# backdrop colour at the horizon without a seam.
		var ground := PlaneMesh.new()
		ground.size = Vector2(400, 400)
		_add(viewport, ground, _mat(felt.darkened(0.12), 1.0))
	var stage := Node3D.new()
	viewport.add_child(stage)
	return stage


func _sky(top: Color, horizon: Color, ground: Color) -> Sky:
	var material := ProceduralSkyMaterial.new()
	material.sky_top_color = top
	material.sky_horizon_color = horizon
	material.ground_horizon_color = horizon
	material.ground_bottom_color = ground
	var sky := Sky.new()
	sky.sky_material = material
	return sky


func _light(parent: Node, degrees: Vector3, color: Color, energy: float) -> DirectionalLight3D:
	var light := DirectionalLight3D.new()
	light.rotation_degrees = degrees
	light.light_color = color
	light.light_energy = energy
	parent.add_child(light)
	return light


## A smooth lacquered surface: rich colour with a soft, clear gloss.
func _mat(color: Color, roughness := 0.3, metallic := 0.0) -> StandardMaterial3D:
	var key := "%s:%s:%s" % [color.to_html(), roughness, metallic]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	_materials[key] = m
	return m


func _add(parent: Node, mesh: Mesh, material: Material, at := Vector3.ZERO, degrees := Vector3.ZERO, scale := Vector3.ONE) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.rotation_degrees = degrees
	node.scale = scale
	parent.add_child(node)
	return node


func _cylinder(radius: float, height: float, top := -1.0, sides := 64) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius if top < 0.0 else top
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = sides
	return mesh


func _sphere(radius: float) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	return mesh


# ---------- pieces ----------

func _pawn(parent: Node3D, color: Color, at: Vector3, scale := 1.0, degrees := Vector3.ZERO) -> MeshInstance3D:
	return _add(parent, Meshes3D.pawn(), _mat(color, 0.18), at, degrees, Vector3.ONE * scale)


## An ivory dice with dark (or `ink`) pips: five in front, three on the right,
## one on top.
func _dice(parent: Node3D, at: Vector3, yaw: float, size := 1.0, ink := Color("#1f2430")) -> void:
	var cube := Node3D.new()
	cube.position = at + Vector3(0, size / 2.0, 0)
	cube.rotation_degrees.y = yaw
	cube.scale = Vector3.ONE * size
	parent.add_child(cube)
	_add(cube, Meshes3D.rounded_box(Vector3.ONE, 0.16), _mat(Color("#fbf7ee"), 0.25))
	var dot := _sphere(0.085)
	var pip := _mat(ink, 0.4)
	var squash := Vector3(1, 1, 0.35)
	for p in [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(0, 0), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)]:
		_add(cube, dot, pip, Vector3(p.x, p.y, 0.5), Vector3.ZERO, squash)
	for p in [Vector2(-0.25, 0.25), Vector2(0, 0), Vector2(0.25, -0.25)]:
		_add(cube, dot, pip, Vector3(0.5, p.y, p.x), Vector3(0, 90, 0), squash)
	_add(cube, _sphere(0.12), _mat(Color("#c0392b"), 0.4), Vector3(0, 0.5, 0), Vector3(90, 0, 0), squash)


## A Ludo board set: a lacquered wooden tray, cream tiles, four coloured yards
## with their wells, the home columns and the centre triangles, with `pawns`
## of each colour waiting in its yard.
func _board(parent: Node3D, pawns := 4, skin := "", rings := false) -> Node3D:
	var board := Node3D.new()
	parent.add_child(board)
	# A board skin's colours, or the classic set's.
	var seats := LUDO if skin == "" else {"RED": BoardThemes.seat(skin, "RED"), "GREEN": BoardThemes.seat(skin, "GREEN"), "YELLOW": BoardThemes.seat(skin, "YELLOW"), "BLUE": BoardThemes.seat(skin, "BLUE")}
	var wood := _mat(WOOD if skin == "" else BoardThemes.frame(skin), 0.22)
	var cream := _mat(CREAM if skin == "" else BoardThemes.tile(skin), 0.35)
	_add(board, Meshes3D.rounded_box(Vector3(16.4, 0.7, 16.4), 0.3), wood, Vector3(0, 0.35, 0))
	_add(board, Meshes3D.rounded_box(Vector3(15.2, 0.2, 15.2), 0.09), _mat(WOOD.darkened(0.15), 0.3), Vector3(0, 0.62, 0))
	var cell := Meshes3D.rounded_box(Vector3(0.9, 0.16, 0.9), 0.07)
	var at := func(x: float, z: float) -> Vector3: return Vector3(x - 7.0, 0.78, z - 7.0)
	for x in 15:
		for z in 15:
			var in_cross := (x >= 6 and x <= 8) or (z >= 6 and z <= 8)
			var in_centre := x >= 6 and x <= 8 and z >= 6 and z <= 8
			if in_cross and not in_centre:
				_add(board, cell, cream, at.call(x, z))
	var corners := {"RED": Vector2(0, 0), "GREEN": Vector2(9, 0), "YELLOW": Vector2(9, 9), "BLUE": Vector2(0, 9)}
	var columns := {"RED": [Vector2(1, 7), Vector2(1, 0)], "GREEN": [Vector2(7, 1), Vector2(0, 1)], "YELLOW": [Vector2(13, 7), Vector2(-1, 0)], "BLUE": [Vector2(7, 13), Vector2(0, -1)]}
	for color: String in corners:
		var tint: Color = seats[color]
		var c: Vector2 = corners[color]
		_add(board, Meshes3D.rounded_box(Vector3(5.6, 0.36, 5.6), 0.16), _mat(tint, 0.3), at.call(c.x + 2.5, c.y + 2.5) + Vector3(0, 0.04, 0))
		if rings:
			# Four white ring sockets in the yard, like the design's board.
			for slot in [Vector2(1.6, 1.6), Vector2(3.4, 1.6), Vector2(1.6, 3.4), Vector2(3.4, 3.4)]:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.42
				ring.outer_radius = 0.72
				ring.rings = 32
				ring.ring_segments = 12
				_add(board, ring, _mat(Color("#f6f1e6"), 0.4), at.call(c.x + slot.x, c.y + slot.y) + Vector3(0, 0.24, 0), Vector3.ZERO, Vector3(1, 0.5, 1))
				_add(board, _cylinder(0.42, 0.04), _mat(tint.darkened(0.25), 0.5), at.call(c.x + slot.x, c.y + slot.y) + Vector3(0, 0.22, 0))
		else:
			_add(board, Meshes3D.rounded_box(Vector3(3.8, 0.2, 3.8), 0.09), cream, at.call(c.x + 2.5, c.y + 2.5) + Vector3(0, 0.16, 0))
		var start: Vector2 = columns[color][0]
		var step: Vector2 = columns[color][1]
		for i in 5:
			var p := start + step * i
			_add(board, cell, _mat(tint, 0.3), at.call(p.x, p.y) + Vector3(0, 0.01, 0))
		var slots := [Vector2(1.6, 1.6), Vector2(3.4, 1.6), Vector2(1.6, 3.4), Vector2(3.4, 3.4)]
		for i in mini(pawns, 4):
			_pawn(board, tint, at.call(c.x + slots[i].x, c.y + slots[i].y) + Vector3(0, 0.26, 0), 1.7)
	var tips := {"RED": [Vector3(-1.5, 0, -1.5), Vector3(-1.5, 0, 1.5)], "GREEN": [Vector3(-1.5, 0, -1.5), Vector3(1.5, 0, -1.5)],
		"YELLOW": [Vector3(1.5, 0, -1.5), Vector3(1.5, 0, 1.5)], "BLUE": [Vector3(-1.5, 0, 1.5), Vector3(1.5, 0, 1.5)]}
	for color: String in tips:
		var pair: Array = tips[color]
		_add(board, Meshes3D.wedge(pair[0], pair[1], Vector3.ZERO, 0.24), _mat(seats[color], 0.3), Vector3(0, 0.72, 0))
	return board


# ---------- the pictures ----------

## The lobby's hero shot, like a board game photographed on felt: the board
## turned a little, pawns in their yards and a few out on the track, two dice
## just thrown and a captured pawn lying on its side.
func _hero(viewport: SubViewport, square: bool) -> void:
	var eye := Vector3(9, 23, 25) if not square else Vector3(8, 27, 24)
	var stage := _studio(viewport, eye, Vector3(1.5, 0, 1.0), FELT, 30.0 if not square else 34.0)
	var board := _board(stage, 3)
	board.rotation_degrees.y = -14.0
	var track := func(x: float, z: float) -> Vector3: return Vector3(x - 7.0, 1.04, z - 7.0)
	_pawn(board, LUDO.RED, track.call(1, 6), 1.7)
	_pawn(board, LUDO.GREEN, track.call(8, 3), 1.7)
	_pawn(board, LUDO.YELLOW, track.call(13, 8), 1.7)
	_pawn(board, LUDO.BLUE, track.call(6, 11), 1.7)
	_dice(stage, Vector3(10.6, 0, 3.6), 24.0, 1.5)
	_dice(stage, Vector3(12.4, 0, 6.2), -38.0, 1.5)
	# Knocked off the board: lying on its side, head towards the camera.
	_pawn(stage, LUDO.GREEN, Vector3(14.6, 0.6, 1.2), 1.7, Vector3(0, -30, 90))


func _mode_classic(viewport: SubViewport) -> void:
	var stage := _studio(viewport, Vector3(0, 30, 24), Vector3(0, 0, 0.8), FELT, 30.0)
	_board(stage, 4).rotation_degrees.y = 45.0


## Four pawns gathered close, the dice thrown in front of them.
func _mode_party(viewport: SubViewport) -> void:
	var stage := _studio(viewport, Vector3(0, 2.6, 4.6), Vector3(0, 0.5, 0), Color("#cf8a3c"), 30.0)
	var spots := [[Vector3(-0.55, 0, -0.45), LUDO.RED], [Vector3(0.5, 0, -0.5), LUDO.GREEN], [Vector3(-0.35, 0, 0.35), LUDO.YELLOW], [Vector3(0.6, 0, 0.3), LUDO.BLUE]]
	for spot in spots:
		_pawn(stage, spot[1], spot[0], 1.45)
	_dice(stage, Vector3(0.15, 0, 1.15), 30.0, 0.42)


## Two partners side by side.
func _mode_team(viewport: SubViewport) -> void:
	var stage := _studio(viewport, Vector3(0, 1.9, 4.4), Vector3(0, 0.7, 0), Color("#7a5ca6"), 30.0)
	_pawn(stage, LUDO.RED, Vector3(-0.42, 0, 0.05), 1.9)
	_pawn(stage, LUDO.YELLOW, Vector3(0.42, 0, 0.05), 1.9)


## The round table: six seats in a ring.
func _mode_big(viewport: SubViewport) -> void:
	var stage := _studio(viewport, Vector3(0, 3.8, 4.6), Vector3(0, 0.1, 0), Color("#2b8a9a"), 30.0)
	_add(stage, _cylinder(1.7, 0.24), _mat(WOOD, 0.22), Vector3(0, 0.12, 0))
	_add(stage, _cylinder(1.55, 0.04), _mat(CREAM, 0.35), Vector3(0, 0.26, 0))
	var colors := [SEATS.RED, SEATS.GREEN, SEATS.YELLOW, SEATS.BLUE, SEATS.PURPLE, SEATS.ORANGE]
	for i in colors.size():
		var a := TAU * i / colors.size()
		var dir := Vector3(cos(a), 0, sin(a))
		_pawn(stage, colors[i], dir * 1.12 + Vector3(0, 0.28, 0), 1.05)


## A portrait: the seat's KayKit hero, head and shoulders in its idle pose,
## on a backdrop of the seat's colour. Yours is the Knight on gold.
func _avatar(viewport: SubViewport, seat: String, you: bool) -> void:
	var color: Color = SEATS[seat]
	var stage := _studio(viewport, Vector3(0, 0, 3), Vector3.ZERO, Color("#e0a020") if you else color.darkened(0.1), 24.0, false)
	var hero: Node3D = load("res://assets/kits/heroes/%s.glb" % HEROES[seat]).instantiate()
	stage.add_child(hero)
	var player := _find_player(hero)
	if player != null and player.has_animation("Idle"):
		player.play("Idle")
		player.seek(0.5, true)
	var head := _head(hero)
	var camera: Camera3D = viewport.get_children().filter(func(n: Node) -> bool: return n is Camera3D)[0]
	camera.look_at_from_position(head + Vector3(0.7, 0.3, 4.6), head + Vector3(0, -0.3, 0))
	# A soft light from the front so the face reads clearly.
	var face := OmniLight3D.new()
	face.position = head + Vector3(1.0, 0.8, 3.5)
	face.light_energy = 0.6
	face.omni_range = 8.0
	viewport.add_child(face)


func _find_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node
	for child in node.get_children():
		var found := _find_player(child)
		if found != null:
			return found
	return null


## The centre of a hero's head, from its skeleton (or the top of its bounds).
func _head(hero: Node3D) -> Vector3:
	var skeletons := hero.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		var skeleton: Skeleton3D = skeletons[0]
		for i in skeleton.get_bone_count():
			if skeleton.get_bone_name(i).to_lower().begins_with("head"):
				return skeleton.global_transform * skeleton.get_bone_global_pose(i).origin + Vector3(0, 0.45, 0)
	var box := Themes3D._bounds(hero, Transform3D.IDENTITY)
	return Vector3(0, box.end.y - 0.6, 0)


## A pawn sprite: lacquered, lit from the top left, seen a little from above,
## its foot at the bottom of the picture, with a gold band at the collar.
func _pawn_sprite(viewport: SubViewport, color: Color) -> void:
	var stage := _studio(viewport, Vector3(0, 1.2, 3.9), Vector3(0, 0.66, 0), Color("#3c3c40"), 30.0, false)
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.16
	m.clearcoat_enabled = true
	m.clearcoat = 0.8
	m.rim_enabled = true
	m.rim = 0.35
	_add(stage, Meshes3D.pawn(), m, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 1.6)
	var band := CylinderMesh.new()
	band.top_radius = 0.205 * 1.6
	band.bottom_radius = 0.205 * 1.6
	band.height = 0.035 * 1.6
	_add(stage, band, _mat(GOLD, 0.25, 0.9), Vector3(0, 0.515 * 1.6, 0))


## A Clockwork Citadel piece, like the painted yard pods: a brass drum with a
## toothed gear rim and rivets, a copper collar, and a glowing cut gem dome
## in the seat's colour on top.
func _clock_piece(viewport: SubViewport, color: Color) -> void:
	var stage := _studio(viewport, Vector3(0, 2.1, 3.2), Vector3(0, 0.42, 0), Color("#3c3c40"), 30.0, false)
	var brass := _mat(Color("#c9a050"), 0.3, 0.9)
	var dark_brass := _mat(Color("#8a6a2e"), 0.4, 0.85)
	var copper := _mat(Color("#a8603c"), 0.35, 0.85)
	_add(stage, _cylinder(0.62, 0.16), dark_brass, Vector3(0, 0.08, 0))
	var tooth := BoxMesh.new()
	tooth.size = Vector3(0.14, 0.15, 0.12)
	for i in 16:
		var a := TAU * i / 16.0
		_add(stage, tooth, dark_brass, Vector3(cos(a), 0, sin(a)) * 0.64 + Vector3(0, 0.08, 0), Vector3(0, -rad_to_deg(a), 0))
	_add(stage, _cylinder(0.5, 0.3), brass, Vector3(0, 0.3, 0))
	for i in 10:
		var a := TAU * i / 10.0
		_add(stage, _sphere(0.035), dark_brass, Vector3(cos(a), 0, sin(a)) * 0.5 + Vector3(0, 0.32, 0))
	_add(stage, _cylinder(0.4, 0.1), copper, Vector3(0, 0.5, 0))
	# A cut jewel: deep colour glowing from inside, a few broad facets.
	var gem := StandardMaterial3D.new()
	gem.albedo_color = color.darkened(0.15)
	gem.roughness = 0.04
	gem.metallic = 0.3
	gem.emission_enabled = true
	gem.emission = color
	gem.emission_energy_multiplier = 0.6
	gem.clearcoat_enabled = true
	gem.rim_enabled = true
	gem.rim = 0.6
	var dome := SphereMesh.new()
	dome.radius = 0.34
	dome.height = 0.5
	dome.radial_segments = 10
	dome.rings = 4
	_add(stage, dome, gem, Vector3(0, 0.58, 0))
	_add(stage, _sphere(0.08), _mat(Color(1, 1, 1), 0.05), Vector3(-0.12, 0.76, 0.14))
	var glow := OmniLight3D.new()
	glow.light_color = color
	glow.light_energy = 1.2
	glow.omni_range = 1.5
	glow.position = Vector3(0, 0.75, 0.3)
	viewport.add_child(glow)


## A Sunken Temple piece, like the crystals painted in the coral yards: a
## tall cut crystal glowing from within, set in a carved stone base with a
## gold band.
func _reef_piece(viewport: SubViewport, color: Color) -> void:
	var stage := _studio(viewport, Vector3(0, 1.6, 4.6), Vector3(0, 0.95, 0), Color("#3c3c40"), 30.0, false)
	var stone := _mat(Color("#b8b2a2"), 0.8)
	_add(stage, _cylinder(0.42, 0.18, 0.36, 8), stone, Vector3(0, 0.09, 0))
	_add(stage, _cylinder(0.37, 0.05, -1.0, 8), _mat(GOLD, 0.25, 0.9), Vector3(0, 0.2, 0))
	var crystal := StandardMaterial3D.new()
	crystal.albedo_color = color.lightened(0.1)
	crystal.roughness = 0.05
	crystal.metallic = 0.25
	crystal.emission_enabled = true
	crystal.emission = color
	crystal.emission_energy_multiplier = 0.7
	crystal.rim_enabled = true
	crystal.rim = 0.8
	crystal.clearcoat_enabled = true
	# A hexagonal prism with a pointed tip, standing flat, and a small one
	# leaning on it.
	for spec in [[0.27, 1.05, 0.38, Vector3(0, 0.2, 0), Vector3.ZERO], [0.13, 0.5, 0.2, Vector3(0.27, 0.2, 0.1), Vector3(0, 0, -18)]]:
		var shaft := _add(stage, _cylinder(spec[0], spec[1], -1.0, 6), crystal, spec[3] + Vector3(0, spec[1] / 2.0, 0), spec[4])
		var tip := _add(stage, _cylinder(spec[0], spec[2], 0.0, 6), crystal, Vector3(0, spec[1] / 2.0 + spec[2] / 2.0, 0))
		tip.reparent(shaft, false)
	var glow := OmniLight3D.new()
	glow.light_color = color
	glow.light_energy = 1.4
	glow.omni_range = 2.0
	glow.position = Vector3(0.3, 1.0, 0.8)
	viewport.add_child(glow)


## A board set seen at an angle on a clear background, for cards: the hero
## (classic colours, two pawns meeting in the middle) or a board skin.
func _iso_board(viewport: SubViewport, skin: String, hero: bool) -> void:
	var stage := _studio(viewport, Vector3(0, 23, 19), Vector3(0, -0.6, 0.4), Color("#3c3c40"), 36.0, false)
	var board := _board(stage, 0, skin, true)
	board.rotation_degrees.y = -28.0
	if hero:
		_pawn(board, LUDO.RED, Vector3(-0.9, 0.7, -0.6), 1.9)
		_pawn(board, LUDO.BLUE, Vector3(0.9, 0.7, 0.5), 1.9)


## The ivory dice with red pips, turned to show three faces.
func _iso_dice(viewport: SubViewport) -> void:
	var stage := _studio(viewport, Vector3(0, 2.6, 3.2), Vector3(0, 0.45, 0), Color("#3c3c40"), 30.0, false)
	_dice(stage, Vector3.ZERO, 30.0, 1.0, Color("#c8403a"))


## A dice skin, three faces showing, for the store and the vault.
func _skin_dice(viewport: SubViewport, skin: String) -> void:
	var stage := _studio(viewport, Vector3(0, 2.6, 3.2), Vector3(0, 0.45, 0), Color("#3c3c40"), 30.0, false)
	var cube := Node3D.new()
	cube.position = Vector3(0, 0.5, 0)
	cube.rotation_degrees.y = 30.0
	stage.add_child(cube)
	var face := _mat(DiceSkins.face(skin), DiceSkins.roughness(skin), DiceSkins.metallic(skin)).duplicate() as StandardMaterial3D
	if DiceSkins.glass(skin):
		face.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		face.albedo_color.a = 0.6
		face.rim_enabled = true
		face.rim = 0.8
		face.emission_enabled = true
		face.emission = DiceSkins.face(skin).darkened(0.5)
	_add(cube, Meshes3D.rounded_box(Vector3.ONE, 0.16), face)
	var pip := _mat(DiceSkins.pip(skin), 0.35, 0.3 if DiceSkins.glass(skin) else 0.0)
	var dot := _sphere(0.085)
	var squash := Vector3(1, 1, 0.35)
	for p in [Vector2(-0.25, -0.25), Vector2(0.25, -0.25), Vector2(0, 0), Vector2(-0.25, 0.25), Vector2(0.25, 0.25)]:
		_add(cube, dot, pip, Vector3(p.x, p.y, 0.5), Vector3.ZERO, squash)
	for p in [Vector2(-0.25, 0.25), Vector2(0, 0), Vector2(0.25, -0.25)]:
		_add(cube, dot, pip, Vector3(0.5, p.y, p.x), Vector3(0, 90, 0), squash)
	_add(cube, _sphere(0.12), _mat(DiceSkins.one(skin), 0.35), Vector3(0, 0.5, 0), Vector3(90, 0, 0), squash)


## A signature pawn wearing its crown, for the Atelier's list.
func _crowned_pawn(viewport: SubViewport, color: Color) -> void:
	var stage := _studio(viewport, Vector3(0, 1.3, 4.6), Vector3(0, 1.0, 0), Color("#3c3c40"), 30.0, false)
	var lacquer := _mat(color, 0.14).duplicate() as StandardMaterial3D
	lacquer.clearcoat_enabled = true
	lacquer.rim_enabled = true
	lacquer.rim = 0.3
	_add(stage, Meshes3D.pawn(), lacquer, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * 2.0)
	var top := Showpieces.crown(0.42)
	top.position = Vector3(0, 0.89 * 2.0 - 0.1, 0)
	stage.add_child(top)


## A small gold crown with ruby points.
func _crown(parent: Node3D, at: Vector3, scale: float) -> void:
	var crown := Node3D.new()
	crown.position = at
	crown.scale = Vector3.ONE * scale
	parent.add_child(crown)
	var gold := _mat(GOLD, 0.28, 0.85)
	_add(crown, _cylinder(0.55, 0.32), gold, Vector3(0, 0.16, 0))
	for i in 5:
		var a := TAU * i / 5.0 + PI / 2.0
		var dir := Vector3(cos(a), 0, sin(a))
		_add(crown, _cylinder(0.11, 0.42, 0.0, 4), gold, dir * 0.5 + Vector3(0, 0.52, 0), Vector3(0, -rad_to_deg(a), 0))
		_add(crown, _sphere(0.08), _mat(Color("#d92b48"), 0.15), dir * 0.5 + Vector3(0, 0.76, 0))


## Cuts a portrait to a circle with a soft edge, so it drops into any ring.
func _cut_circle(image: Image) -> void:
	image.convert(Image.FORMAT_RGBA8)
	var c := Vector2(image.get_width(), image.get_height()) / 2.0
	var r := minf(c.x, c.y)
	for y in image.get_height():
		for x in image.get_width():
			var pixel := image.get_pixel(x, y)
			pixel.a = clampf(r - Vector2(x + 0.5, y + 0.5).distance_to(c), 0.0, 1.0)
			image.set_pixel(x, y, pixel)
