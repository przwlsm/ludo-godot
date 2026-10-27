class_name Board3DView
extends BoardSurface
## The board as a lit 3D diorama for the four-seat game: a stone board of
## rounded tiles with gold safe stars, raised round yards with gold rims, the
## centre triangles under a floating crystal, and glossy 3D pawns that hop,
## squash and fly home when captured. The theme (Themes3D) dresses the scene
## around it: island, buildings, trees, water, sky.
##
## Fills the whole screen behind the interface; fit_to() frames the board into
## the screen rectangle the layout leaves for it, and the scenery spills out
## around it. Board grid units are world units: one tile is 1 x 1.

const STEP_SECONDS := 0.18
const ENTER_SECONDS := 0.38
const CAPTURE_SECONDS := 0.6
const TILE_TOP := 0.22
const YARD_TOP := 0.42
const FINISH_TOP := 0.34
const PITCH := 56.0
const FOV := 30.0
## The ring around pawns that can move: amber reads on cream and every seat colour.
const SELECT := Color("#ffb800")

var theme_id := Themes3D.DEFAULT
## A store preview: no game, the whole island in view, turning slowly.
var showcase := false

var _theme: Dictionary
var _state: GameState
var _quarter_turns := 0
var _viewport: SubViewport
var _camera: Camera3D
var _root: Node3D
var _world: Node3D
var _scenery: Node3D
var _board: Node3D
var _pawns := {}  # piece id -> Node3D
var _moving := {}
var _playable: Array[Piece] = []
var _targets: Array[Node3D] = []
## The soft glow under each pawn that can move.
var _halos: Array[Node3D] = []

static var _halo_texture: GradientTexture2D
var _rims := {}  # colour -> StandardMaterial3D (the yard rim, for the turn glow)
var _crystal: Node3D
var _fit := Rect2()
var _time := 0.0
var _shake := 0.0
var _materials := {}
## Seat colour -> the AnimationPlayer of the champion guarding that yard.
var champions := {}
## The champions themselves, turned to face the camera whichever way the board turns.
var champion_nodes: Array[Node3D] = []
var _cheered := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_theme = Themes3D.get_theme(theme_id)
	var container := SubViewportContainer.new()
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	container.add_child(_viewport)
	_build_world()
	_world = Node3D.new()
	_viewport.add_child(_world)
	_scenery = Node3D.new()
	_world.add_child(_scenery)
	_root = Node3D.new()
	_root.rotation.y = -PI / 2.0 * _quarter_turns
	_world.add_child(_root)
	_board = Node3D.new()
	_root.add_child(_board)
	_build_board()
	Themes3D.dress(theme_id, _root, _scenery, self)
	_face_champions()
	resized.connect(_frame_camera)


## Frames the board into `rect` (this control's coordinates).
func fit_to(rect: Rect2) -> void:
	_fit = rect
	_frame_camera()


func face(color: String, _count: int) -> void:
	_quarter_turns = posmod(3 - PlayerColors.CLASSIC.find(color), 4)
	if _root != null:
		_root.rotation.y = -PI / 2.0 * _quarter_turns
		_face_champions()


## Turns each champion toward the camera, angled a little towards the board's
## middle, so every face is seen whichever seat the board turns to.
func _face_champions() -> void:
	for hero in champion_nodes:
		var world_x := (_root.transform * hero.position).x
		hero.rotation.y = clampf(-world_x * 0.05, -0.6, 0.6) - _root.rotation.y


func corner_of(color: String) -> int:
	return (PlayerColors.CLASSIC.find(color) + _quarter_turns) % 4


func show_state(state: GameState) -> void:
	_state = state
	_moving.clear()
	for player in state.players:
		for piece in player.pieces:
			if not _pawns.has(piece.id):
				_pawns[piece.id] = _make_pawn(piece.color)
			_pawns[piece.id].scale = Vector3.ONE
	_place_all()


func show_choices(moves: Array[Move]) -> void:
	clear_choices()
	var color := GameEngine.controlled_color(_state)
	for piece in _state.player_of(color).pieces:
		for move in moves:
			if piece.progress == move.from_progress:
				_playable.append(piece)
				break
	# Each pawn that can move stands in a soft glow of its colour; each place
	# it could go gets a quieter marker.
	for piece in _playable:
		var halo := _halo(SELECT, 2.2)
		halo.position = _pawns[piece.id].get_meta("rest", _pawns[piece.id].position) + Vector3(0, 0.03, 0)
		_board.add_child(halo)
		_halos.append(halo)
	for move in moves:
		var piece := _state.piece_by_id(move.piece_id)
		var marker := _halo(SELECT, 1.05)
		marker.position = _spot(piece.color, move.to_progress, BoardLayout.slot_of(piece)) + Vector3(0, 0.03, 0)
		_board.add_child(marker)
		_targets.append(marker)


func clear_choices() -> void:
	_playable.clear()
	for node in _targets + _halos:
		node.queue_free()
	_targets.clear()
	_halos.clear()


func animate_move(move: Move, before: GameState, after: GameState) -> void:
	clear_choices()
	var piece := before.piece_by_id(move.piece_id)
	var slot := BoardLayout.slot_of(piece)
	var pawn: Node3D = _pawns[move.piece_id]
	_moving[move.piece_id] = true
	if move.from_progress == Piece.YARD:
		coin_entered.emit(piece.color)
		await _arc(pawn, _spot(piece.color, 1, slot), ENTER_SECONDS / speed, 1.4)
		hopped.emit()
	else:
		for progress in range(move.from_progress + 1, move.to_progress + 1):
			await _arc(pawn, _spot(piece.color, progress, slot), STEP_SECONDS / speed, 0.6)
			if not is_inside_tree():
				return
			hopped.emit()
	_moving.erase(move.piece_id)
	if not move.captured_ids.is_empty():
		_shake = 1.0
		coin_captured.emit(_screen(pawn.global_position))
		_burst(pawn.position + Vector3(0, 0.4, 0), Color.WHITE, 24)
		var flight: Signal
		for id in move.captured_ids:
			var captured := before.piece_by_id(id)
			_moving[id] = true
			_burst(pawn.position + Vector3(0, 0.5, 0), Themes3D.seat(_theme, captured.color), 18)
			flight = _arc(_pawns[id], _spot(captured.color, Piece.YARD, BoardLayout.slot_of(captured)), CAPTURE_SECONDS / speed, 3.5)
		await flight
		if not is_inside_tree():
			return
	if move.to_progress == LudoBoard.finish_progress(before.player_count()):
		coin_home.emit(piece.color, _screen(pawn.global_position))
		_burst(pawn.position + Vector3(0, 0.6, 0), Themes3D.seat(_theme, piece.color), 34)
		_burst(pawn.position + Vector3(0, 0.6, 0), Color("#ffe08a"), 20)
	show_state(after)


func _process(delta: float) -> void:
	_time += delta
	if showcase:
		_world.rotation.y += delta * 0.18
	var pulse := 0.5 + 0.5 * sin(_time * 4.2)
	# The champion of the seat on turn cheers once, then idles again.
	if active_color != _cheered:
		_cheered = active_color
		var player: AnimationPlayer = champions.get(active_color)
		if player != null and player.has_animation("Cheer"):
			player.play("Cheer", 0.2)
			player.queue("Idle")
	for color: String in _rims:
		var lit := color == active_color
		_rims[color].emission_energy_multiplier = lerpf(_rims[color].emission_energy_multiplier, (1.2 + 1.6 * pulse) if lit else 0.15, minf(1.0, delta * 8.0))
	# Movable pawns lift a little and float gently; their glows breathe.
	var breath := 0.5 + 0.5 * sin(_time * 3.0)
	for piece in _playable:
		var pawn: Node3D = _pawns[piece.id]
		var base: Vector3 = pawn.get_meta("rest", pawn.position)
		pawn.position = pawn.position.lerp(base + Vector3(0, 0.14 + 0.05 * breath, 0), minf(1.0, delta * 10.0))
	for halo in _halos:
		halo.material_override.albedo_color.a = 0.7 + 0.3 * breath
		halo.scale = Vector3.ONE * (0.96 + 0.06 * breath)
	for marker in _targets:
		marker.material_override.albedo_color.a = 0.45 + 0.4 * breath
	if _crystal != null:
		_crystal.rotation.y += delta * 0.8
		_crystal.position.y = 1.35 + 0.12 * sin(_time * 1.6)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 3.0)
		var amount := _shake * _shake * 0.18
		_board.position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * amount
	elif _board.position != Vector3.ZERO:
		_board.position = Vector3.ZERO


func _gui_input(event: InputEvent) -> void:
	if _playable.is_empty():
		return
	var tap := event as InputEventMouseButton
	if tap == null or not tap.pressed or tap.button_index != MOUSE_BUTTON_LEFT:
		return
	var best: Piece = null
	var best_distance := maxf(48.0, _fit.size.x / 16.0 * 1.1)
	for piece in _playable:
		var at := _screen(_pawns[piece.id].global_position + Vector3(0, 0.4, 0))
		var distance := tap.position.distance_to(at)
		if distance < best_distance:
			best = piece
			best_distance = distance
	if best != null:
		accept_event()
		piece_tapped.emit(best)


# ---------- geometry ----------

## A grid point (BoardLayout units) on the board, in board space.
static func local(grid: Vector2) -> Vector3:
	return Vector3(grid.x - 7.5, 0.0, grid.y - 7.5)


func _spot(color: String, progress: int, slot: int) -> Vector3:
	var p := local(BoardLayout.point_for(color, progress, slot, 4))
	if progress == Piece.YARD:
		p.y = YARD_TOP
	elif progress == LudoBoard.finish_progress(4):
		p.y = FINISH_TOP
	else:
		p.y = TILE_TOP
	return p


func _screen(world: Vector3) -> Vector2:
	return _camera.unproject_position(world)


## Puts every resting pawn on its spot; pawns sharing a spot fan out.
func _place_all() -> void:
	var groups := {}
	for player in _state.players:
		for piece in player.pieces:
			var spot := _spot(piece.color, piece.progress, BoardLayout.slot_of(piece))
			var key := Vector3i((spot * 10.0).round())
			if not groups.has(key):
				groups[key] = []
			groups[key].append([piece, spot])
	for key in groups:
		var stack: Array = groups[key]
		for i in stack.size():
			var piece: Piece = stack[i][0]
			var spot: Vector3 = stack[i][1]
			if stack.size() > 1:
				var angle := TAU * i / stack.size()
				spot += Vector3(cos(angle), 0, sin(angle)) * 0.2
			var pawn: Node3D = _pawns[piece.id]
			pawn.position = spot
			pawn.set_meta("rest", spot)
			pawn.scale = Vector3.ONE * (0.8 if stack.size() > 1 else 1.0)


func _arc(pawn: Node3D, target: Vector3, seconds: float, height: float) -> Signal:
	var start := pawn.position
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		pawn.position = start.lerp(target, t) + Vector3(0, 4.0 * t * (1.0 - t) * height, 0)
	, 0.0, 1.0, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: pawn.set_meta("rest", target))
	# A quick squash as it lands.
	tween.tween_property(pawn, "scale", Vector3(1.18, 0.8, 1.18), 0.05)
	tween.tween_property(pawn, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tween.finished


# ---------- camera and light ----------

func _frame_camera() -> void:
	if _camera == null or size.x <= 0.0:
		return
	var fit := _fit if _fit.size.x > 0.0 else Rect2(Vector2(0, size.y * 0.2), Vector2(size.x, size.x))
	# The board fills most of the slot; the island and its towers show around it.
	# How much of the slot the board fills; a plain table fills nearly all of it.
	var board_width: float = 16.6 / (0.5 if showcase else _theme.get("fill", 0.76))
	# The width of the world the screen must show so the board fills `fit`.
	var visible_width := board_width * size.x / fit.size.x
	var distance := visible_width / (2.0 * tan(deg_to_rad(FOV) / 2.0))
	var pitch := deg_to_rad(PITCH)
	_camera.position = Vector3(0, sin(pitch) * distance, cos(pitch) * distance)
	_camera.rotation = Vector3(-pitch, 0, 0)
	var visible_height := visible_width * size.y / size.x
	var fit_center := fit.get_center()
	_camera.v_offset = -(size.y / 2.0 - fit_center.y) / size.y * visible_height
	_camera.h_offset = (fit_center.x - size.x / 2.0) / size.x * visible_width * -1.0
	_camera.far = distance * 4.0


func _build_world() -> void:
	# The camera looks down, so the backdrop is a deep sky colour with a soft
	# glow far below the island, lighter at the centre, for depth.
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = _theme.get("backdrop", _theme.sky_top)
	# A soft fill from the sky's own colour; the sun does the modelling.
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = _theme.sky_horizon.lerp(Color(0.55, 0.6, 0.7), 0.5)
	environment.ambient_light_energy = _theme.get("ambient", 0.55)
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = _theme.get("exposure", 1.0)
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.06
	environment.adjustment_contrast = 1.08
	if _lacquer():
		# True colours, like a studio photo of a board set.
		environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		environment.adjustment_enabled = false
	if _theme.has("fog"):
		environment.fog_enabled = true
		environment.fog_light_color = _theme.fog
		environment.fog_density = 0.005
		environment.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = environment
	_viewport.add_child(world)
	var glow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(260, 260)
	glow.mesh = plane
	var glow_material := StandardMaterial3D.new()
	glow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_material.albedo_texture = Textures.soft()
	glow_material.albedo_color = Color(_theme.sky_horizon, 0.85)
	glow.material_override = glow_material
	glow.position = Vector3(0, -45, 0)
	_viewport.add_child(glow)
	var sun := DirectionalLight3D.new()
	sun.light_color = _theme.sun
	sun.light_energy = _theme.get("sun_energy", 1.1)
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 60.0
	if _lacquer():
		sun.shadow_blur = 2.5
	_viewport.add_child(sun)
	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_viewport.add_child(_camera)


# ---------- the board ----------

func material(color: Color, roughness := 0.6, metallic := 0.0, emission := Color.BLACK) -> StandardMaterial3D:
	var key := "%s:%s:%s:%s" % [color.to_html(), roughness, metallic, emission.to_html()]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if emission != Color.BLACK:
		m.emission_enabled = true
		m.emission = emission
	_materials[key] = m
	return m


func mesh(parent: Node3D, shape: Mesh, mat: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = mat
	node.position = at
	parent.add_child(node)
	return node


## Whether the theme is a plain lacquered board set (the Classic Table): smooth
## wood and cream with soft colours, no stone, marble or crystal.
func _lacquer() -> bool:
	return _theme.get("style", "") == "lacquer"


func _build_board() -> void:
	var t := _theme
	var lacquer := _lacquer()
	# The slab the board is carved from, and its inset floor.
	var slab_tex: String = t.get("slab_tex", "slate_floor")
	var slab := material(t.slab, 0.22) if lacquer else textured(slab_tex, Color.WHITE.lerp(t.slab, 0.45), 0.18, 0.7)
	var floor_material := material(t.floor, 0.3) if lacquer else textured(slab_tex, Color.WHITE.lerp(t.floor, 0.75), 0.22, 0.8)
	mesh(_board, Meshes3D.rounded_box(Vector3(16.6, 0.7, 16.6), 0.28), slab, Vector3(0, -0.35, 0))
	mesh(_board, Meshes3D.rounded_box(Vector3(15.4, 0.2, 15.4), 0.08), floor_material, Vector3(0, 0.0, 0))

	var tile_shape := Meshes3D.rounded_box(Vector3(0.92, 0.2, 0.92), 0.06)
	# Polished marble tiles (or smooth cream ones on a lacquered set); the
	# coloured ones are in the seat colour.
	var plain := material(t.tile, 0.35) if lacquer else textured("marble_01", t.tile, 0.35, 0.18)
	var track := BoardLayout.track()
	for square in track.size():
		mesh(_board, tile_shape, plain, local(BoardLayout.cell_center(track[square])) + Vector3(0, 0.12, 0))
	for color in PlayerColors.CLASSIC:
		var seat := material(Themes3D.seat(t, color), 0.3) if lacquer else textured("marble_01", Themes3D.seat(t, color).lightened(0.12), 0.35, 0.2)
		var entry := LudoBoard.entry_square(color)
		mesh(_board, tile_shape, seat, local(BoardLayout.cell_center(track[entry])) + Vector3(0, 0.125, 0))
		for cell in BoardLayout.HOME[color]:
			mesh(_board, tile_shape, seat, local(BoardLayout.cell_center(cell)) + Vector3(0, 0.125, 0))
		_arrow(track[entry], track[(entry + 1) % track.size()], material(Color(1, 1, 1, 1), 0.4))
		_build_yard(color)
	var gold := material(t.rim, 0.3, 0.6)
	for square in track.size():
		if LudoBoard.is_safe_square(square) and not _is_entry(square):
			mesh(_board, Meshes3D.star(0.32, 0.45, 0.04), gold, local(BoardLayout.cell_center(track[square])) + Vector3(0, TILE_TOP + 0.005, 0))
	_build_center()


func _is_entry(square: int) -> bool:
	for color in PlayerColors.CLASSIC:
		if LudoBoard.entry_square(color) == square:
			return true
	return false


## A small raised arrow on an entry tile, pointing along the track.
func _arrow(from: Vector2i, to: Vector2i, mat: Material) -> void:
	var at := local(BoardLayout.cell_center(from))
	var dir := Vector3(to.x - from.x, 0, to.y - from.y).normalized()
	var side := Vector3(-dir.z, 0, dir.x)
	var tip := dir * 0.28
	var shape := Meshes3D.wedge(tip, -dir * 0.18 + side * 0.24, -dir * 0.18 - side * 0.24, 0.04)
	mesh(_board, shape, mat, at + Vector3(0, TILE_TOP + 0.005, 0))


func _build_yard(color: String) -> void:
	var t := _theme
	var tint := Themes3D.seat(t, color)
	var center := local(Vector2(BoardLayout.YARD_ORIGIN[color]) + Vector2(3, 3))
	if _lacquer():
		_build_square_yard(color, tint, center)
		return
	# A stone plinth, then the coloured round platform with a glowing gold rim.
	mesh(_board, Meshes3D.rounded_box(Vector3(5.7, 0.3, 5.7), 0.4), textured("granite_tile", Color.WHITE.lerp(t.plinth, 0.5), 0.3, 0.55), center + Vector3(0, 0.15, 0))
	var disc := CylinderMesh.new()
	disc.top_radius = 2.35
	disc.bottom_radius = 2.45
	disc.height = 0.26
	disc.radial_segments = 48
	mesh(_board, disc, textured("marble_01", tint.lightened(0.08), 0.3, 0.22), center + Vector3(0, YARD_TOP - 0.13, 0))
	var rim := TorusMesh.new()
	rim.inner_radius = 2.3
	rim.outer_radius = 2.52
	rim.rings = 48
	var rim_material := StandardMaterial3D.new()
	rim_material.albedo_color = t.rim
	rim_material.metallic = 0.65
	rim_material.roughness = 0.3
	rim_material.emission_enabled = true
	rim_material.emission = tint.lightened(0.3)
	rim_material.emission_energy_multiplier = 0.15
	mesh(_board, rim, rim_material, center + Vector3(0, YARD_TOP - 0.02, 0))
	_rims[color] = rim_material
	var socket := CylinderMesh.new()
	socket.top_radius = 0.42
	socket.bottom_radius = 0.42
	socket.height = 0.04
	socket.radial_segments = 32
	for slot in 4:
		mesh(_board, socket, material(tint.darkened(0.3), 0.6), _spot(color, Piece.YARD, slot) + Vector3(0, 0.0, 0))


## A lacquered set's yard: a square in the seat colour with a cream well for
## the pawns, edged by a slim strip that glows on the seat's turn.
func _build_square_yard(color: String, tint: Color, center: Vector3) -> void:
	var edge := StandardMaterial3D.new()
	edge.albedo_color = tint.darkened(0.25)
	edge.roughness = 0.3
	edge.emission_enabled = true
	edge.emission = tint.lightened(0.3)
	edge.emission_energy_multiplier = 0.15
	mesh(_board, Meshes3D.rounded_box(Vector3(5.85, 0.06, 5.85), 0.03), edge, center + Vector3(0, YARD_TOP - 0.14, 0))
	_rims[color] = edge
	mesh(_board, Meshes3D.rounded_box(Vector3(5.6, 0.32, 5.6), 0.15), material(tint, 0.3), center + Vector3(0, YARD_TOP - 0.22, 0))
	mesh(_board, Meshes3D.rounded_box(Vector3(3.8, 0.12, 3.8), 0.05), material(_theme.tile, 0.35), center + Vector3(0, YARD_TOP - 0.06, 0))


func _build_center() -> void:
	var t := _theme
	for color in PlayerColors.CLASSIC:
		var corners: Array = BoardLayout.CENTER_TRIANGLES[color]
		var shape := Meshes3D.wedge(local(corners[0]), local(corners[1]), local(corners[2]), 0.12)
		var face := material(Themes3D.seat(t, color), 0.3) if _lacquer() else textured("marble_01", Themes3D.seat(t, color).lightened(0.12), 0.35, 0.2)
		mesh(_board, shape, face, Vector3(0, 0.2, 0))
	if _lacquer():
		# A plain set has no pedestal or crystal in the middle.
		return
	var pedestal := CylinderMesh.new()
	pedestal.top_radius = 0.78
	pedestal.bottom_radius = 0.95
	pedestal.height = 0.45
	pedestal.radial_segments = 8
	mesh(_board, pedestal, textured("granite_tile", Color.WHITE.lerp(t.plinth, 0.5), 0.5, 0.5), Vector3(0, 0.5, 0))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.72
	ring.outer_radius = 0.88
	mesh(_board, ring, material(t.rim, 0.3, 0.6), Vector3(0, 0.74, 0))
	_crystal = Node3D.new()
	_board.add_child(_crystal)
	mesh(_crystal, Meshes3D.crystal(0.32, 1.0), material(t.crystal, 0.1, 0.0, t.crystal), Vector3(0, -0.5, 0))
	var glow := OmniLight3D.new()
	glow.light_color = t.crystal
	glow.light_energy = 1.6
	glow.omni_range = 4.5
	_crystal.add_child(glow)


# ---------- pieces and effects ----------

func _make_pawn(color: String) -> Node3D:
	var pawn := Node3D.new()
	_board.add_child(pawn)
	var tint := Themes3D.seat(_theme, color)
	# Lacquered pawns: deep colour under a glossy, slightly metallic finish.
	var body := mesh(pawn, Meshes3D.pawn(), material(tint, 0.12, 0.15), Vector3.ZERO)
	body.scale = Vector3(1.55, 1.55, 1.55)
	var shadow := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.9, 0.9)
	shadow.mesh = quad
	shadow.rotation_degrees = Vector3(-90, 0, 0)
	shadow.position = Vector3(0, 0.01, 0)
	var shadow_material := StandardMaterial3D.new()
	shadow_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_material.albedo_texture = Textures.soft()
	shadow_material.albedo_color = Color(0, 0, 0, 0.45)
	shadow.material_override = shadow_material
	pawn.add_child(shadow)
	return pawn


## A ring lying on the board: a crisp band with a soft
## glow outside it and a faint tint inside, readable on any tile.
func _halo(color: Color, width: float) -> MeshInstance3D:
	if _halo_texture == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.5, 0.56, 0.78, 0.86, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.16), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
		_halo_texture = GradientTexture2D.new()
		_halo_texture.gradient = gradient
		_halo_texture.fill = GradientTexture2D.FILL_RADIAL
		_halo_texture.fill_from = Vector2(0.5, 0.5)
		_halo_texture.fill_to = Vector2(1.0, 0.5)
		_halo_texture.width = 128
		_halo_texture.height = 128
	var quad := QuadMesh.new()
	quad.size = Vector2(width, width)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_texture = _halo_texture
	m.albedo_color = color
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = m
	node.rotation_degrees = Vector3(-90, 0, 0)
	return node


## A burst of glowing sparks at a board point.
func _burst(at: Vector3, color: Color, amount: int) -> void:
	var sparks := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.22, 0.22)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_texture = Textures.soft()
	m.vertex_color_use_as_albedo = true
	quad.material = m
	sparks.mesh = quad
	sparks.amount = amount
	sparks.one_shot = true
	sparks.explosiveness = 0.95
	sparks.lifetime = 0.8
	sparks.direction = Vector3.UP
	sparks.spread = 70.0
	sparks.initial_velocity_min = 2.5
	sparks.initial_velocity_max = 5.0
	sparks.gravity = Vector3(0, -9, 0)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	fade.colors = PackedColorArray([color.lightened(0.4), color, Color(color, 0)])
	sparks.color_ramp = fade
	sparks.position = at
	_board.add_child(sparks)
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)


## A realistic material from a CC0 photo texture in assets/textures/ (colour and
## normal maps), tinted by `tint`. Mapped in world space from all three sides,
## so every tile shows a different part of the stone and nothing stretches.
func textured(texture: String, tint := Color.WHITE, scale := 0.3, roughness := 0.8, metallic := 0.0) -> StandardMaterial3D:
	var key := "tex:%s:%s:%s:%s:%s" % [texture, tint.to_html(), scale, roughness, metallic]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/%s_diff.jpg" % texture)
	m.albedo_color = tint
	var normal_path := "res://assets/textures/%s_nor.jpg" % texture
	if ResourceLoader.exists(normal_path):
		m.normal_enabled = true
		m.normal_texture = load(normal_path)
		m.normal_scale = 0.9
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	m.roughness = roughness
	m.metallic = metallic
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_materials[key] = m
	return m
