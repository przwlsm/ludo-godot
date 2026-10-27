class_name ArenaMap
extends Control
## The Royal Road as a 3D tournament arena: a raised platform of eight themed
## zones, one per cup hall, climbing in terraces from the Village by the START
## flag to the golden Summit at the GOAL. A Ludo track winds through every
## zone. Floating markers show each hall's number, a lock, or a crown once won;
## a pawn stands on the hall the player is up to. Tap a zone to select it.

signal zone_selected(hall_id: String)

const FOV := 32.0
const PITCH := 54.0
## Zone blocks: two columns by four rows, the track snaking left and right.
const ZONE_SIZE := Vector2(6.2, 5.0)
const COLUMNS := [-3.1, 3.1]
const ROWS := [7.5, 2.5, -2.5, -7.5]
## The track's ends and turns, on the platform (x, z).
const TRACK := [Vector2(-5.6, 9.6), Vector2(-5.6, 7.5), Vector2(5.6, 7.5), Vector2(5.6, 2.5), Vector2(-5.6, 2.5),
	Vector2(-5.6, -2.5), Vector2(5.6, -2.5), Vector2(5.6, -7.5), Vector2(-2.6, -7.5)]
const TILE_STEP := 0.95
## Top of the platform, then how much each hall's terrace rises over the last.
const BASE_TOP := 0.0
const TERRACE := 0.13
## How much bigger the props stand than their listed size, so they read on a phone.
const PROP_SCALE := 1.45
const TRACK_TINTS := [Color("#cc4a3e"), Color("#2f9058"), Color("#e4aa36"), Color("#3a70b8")]

## hall id -> "won", "open" or "locked".
var states := {}
var selected := ""
## The hall the player is up to: the pawn stands there.
var here := ""

var _viewport: SubViewport
var _camera: Camera3D
var _world: Node3D
var _pawn: Node3D
var _halo: MeshInstance3D
var _badges := {}  # hall id -> Control
var _labels: Array = []  # [Control, world position]
var _intro := 0.0
var _time := 0.0
var _press_at := Vector2(-1, -1)
var _materials := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	var container := SubViewportContainer.new()
	container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	container.stretch = true
	container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(container)
	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.transparent_bg = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	container.add_child(_viewport)
	_build_world()
	_world = Node3D.new()
	_viewport.add_child(_world)
	_build_platform()
	for i in Cups.HALLS.size():
		_build_zone(i, Cups.HALLS[i].id)
	_build_track()
	_build_markers()
	resized.connect(_frame_camera)
	create_tween().tween_property(self, "_intro", 1.0, 1.1).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


## Shows each hall's state, the selected hall and where the pawn stands.
func show_state(p_states: Dictionary, p_selected: String, p_here: String) -> void:
	states = p_states
	selected = p_selected
	if p_here != here:
		here = p_here
		_move_pawn()
	for id: String in _badges:
		_badges[id].queue_redraw()
	if _halo != null:
		_halo.position = _zone_center(_index_of(selected)) + Vector3(0, 0.04, 0)


func _process(delta: float) -> void:
	_time += delta
	_frame_camera()
	if _halo != null:
		_halo.material_override.albedo_color.a = 0.55 + 0.35 * sin(_time * 3.0)
	if _pawn != null:
		_pawn.position.y = _pawn.get_meta("rest", 0.0) + 0.12 * absf(sin(_time * 2.4))
	_place_overlays()


func _gui_input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if tap == null or tap.button_index != MOUSE_BUTTON_LEFT:
		return
	if tap.pressed:
		_press_at = tap.position
		return
	if _press_at.x < 0.0 or tap.position.distance_to(_press_at) > 24.0:
		return
	_press_at = Vector2(-1, -1)
	var best := ""
	var best_distance := 130.0
	for i in Cups.HALLS.size():
		var id: String = Cups.HALLS[i].id
		for point in [_screen(_zone_center(i)), _badges[id].position + _badges[id].size / 2.0]:
			var distance: float = tap.position.distance_to(point)
			if distance < best_distance:
				best = id
				best_distance = distance
	if best != "":
		accept_event()
		App.feedback.tap()
		zone_selected.emit(best)


# ---------- the scene ----------

func _build_world() -> void:
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.92, 0.93, 1.0)
	environment.ambient_light_energy = 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = environment
	_viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -35, 0)
	sun.light_color = Color("#fff4e6")
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.shadow_blur = 2.0
	sun.directional_shadow_max_distance = 80.0
	_viewport.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, 150, 0)
	fill.light_color = Color("#dbe6ff")
	fill.light_energy = 0.25
	_viewport.add_child(fill)
	_camera = Camera3D.new()
	_camera.fov = FOV
	_viewport.add_child(_camera)


## The white base the zones stand on, with a soft shadow under it.
func _build_platform() -> void:
	var width := ZONE_SIZE.x * 2.0 + 0.8
	var depth := ZONE_SIZE.y * 4.0 + 1.8
	_mesh(Meshes3D.rounded_box(Vector3(width, 0.9, depth), 0.35), _mat(Color("#f3f1ec"), 0.4), Vector3(0, BASE_TOP - 0.45, -0.3))
	var shadow := QuadMesh.new()
	shadow.size = Vector2(width * 1.5, depth * 1.35)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = Textures.soft()
	m.albedo_color = Color(0, 0, 0, 0.5)
	_mesh(shadow, m, Vector3(1.2, BASE_TOP - 1.0, 0.6), Vector3(-90, 0, 0))


func _build_zone(index: int, hall_id: String) -> void:
	var spec := ArenaZones.zone(hall_id)
	var center := _zone_center(index)
	var top := center.y
	var ground: Color = spec.ground
	var roughness := 0.12 if spec.get("glossy", false) else 0.5
	_mesh(Meshes3D.rounded_box(Vector3(ZONE_SIZE.x - 0.06, top + 0.2, ZONE_SIZE.y - 0.06), 0.14), _mat(ground.darkened(0.12), 0.5), Vector3(center.x, top / 2.0 - 0.1, center.z))
	_mesh(Meshes3D.rounded_box(Vector3(ZONE_SIZE.x - 0.12, 0.12, ZONE_SIZE.y - 0.12), 0.06), _mat(ground, roughness), Vector3(center.x, top - 0.05, center.z))
	if spec.get("summit", false):
		_build_summit(center)
	for prop: Array in spec.props:
		# Props spread a little wider than listed but stay clear of the track.
		var dz: float = prop[3]
		var at := center + Vector3(prop[2] * 1.1, (prop[4] if prop.size() > 4 else 0.0) * PROP_SCALE, dz + signf(dz) * 0.15)
		var mode: String = prop[5] if prop.size() > 5 else ""
		Themes3D.place(_world, prop[0], at, prop[1] * PROP_SCALE, deg_to_rad(15.0 * (index % 3) - 15.0), mode, {"grass": Color("#3c9a3a")})


## The goal: a golden mound with the Legends trophy and throne on it.
func _build_summit(center: Vector3) -> void:
	var gold := _mat(Color("#e0a020"), 0.28, 0.85)
	var mound := CylinderMesh.new()
	mound.top_radius = 1.25
	mound.bottom_radius = 1.5
	mound.height = 0.7
	mound.radial_segments = 48
	var base := center + Vector3(-1.4, 0.0, -1.2)
	_mesh(mound, _mat(Color("#f6dc8a"), 0.4), base + Vector3(0, 0.35, 0))
	var profile := PackedVector2Array()
	for p in [[0.0, 0.0], [0.34, 0.0], [0.3, 0.06], [0.12, 0.14], [0.07, 0.4], [0.07, 0.6], [0.14, 0.7], [0.28, 0.78],
			[0.44, 0.98], [0.52, 1.24], [0.54, 1.46], [0.5, 1.46], [0.47, 1.26], [0.0, 1.2]]:
		profile.append(Vector2(p[0], p[1]))
	var trophy := _mesh(Meshes3D.lathe("arena_trophy", profile, 40), gold, base + Vector3(0, 0.7, 0))
	trophy.scale = Vector3.ONE * 1.25
	for side in [-1.0, 1.0]:
		var handle := TorusMesh.new()
		handle.inner_radius = 0.18
		handle.outer_radius = 0.26
		_mesh(handle, gold, base + Vector3(side * 0.7, 0.7 + 1.42, 0), Vector3(90, 0, 0))
	_mesh(Meshes3D.star(0.22, 0.45, 0.04), _mat(Color("#d92b48"), 0.2), base + Vector3(0, 0.7 + 1.55, 0.6), Vector3(90, 0, 0))


## The Ludo track: cream tiles every step along the route, every fourth in a
## seat colour, each sitting on the terrace beneath it.
func _build_track() -> void:
	var shape := Meshes3D.rounded_box(Vector3(0.82, 0.12, 0.82), 0.06)
	var cream := _mat(Color("#f2e6cc"), 0.35)
	var count := 0
	for i in TRACK.size() - 1:
		var a: Vector2 = TRACK[i]
		var b: Vector2 = TRACK[i + 1]
		var steps := maxi(1, int(round(a.distance_to(b) / TILE_STEP)))
		for s in steps:
			var p := a.lerp(b, float(s) / steps)
			var tint: Color = TRACK_TINTS[(count / 4) % 4] if count % 4 == 3 else Color.TRANSPARENT
			_mesh(shape, cream if tint.a == 0.0 else _mat(tint, 0.3), Vector3(p.x, _ground_at(p) + 0.06, p.y))
			count += 1
	var end: Vector2 = TRACK[TRACK.size() - 1]
	_mesh(shape, cream, Vector3(end.x, _ground_at(end) + 0.06, end.y))
	Themes3D.place(_world, "castle/flag", Vector3(TRACK[0].x - 0.6, _ground_at(TRACK[0]) + 0.12, TRACK[0].y), 1.2, 0.0, "tint:#3a70b8")


func _build_markers() -> void:
	for i in Cups.HALLS.size():
		var id: String = Cups.HALLS[i].id
		var badge := Control.new()
		badge.size = Vector2(150, 118)
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.draw.connect(_draw_badge.bind(badge, i, id))
		add_child(badge)
		_badges[id] = badge
	for spec in [["START", Color("#3a70b8"), Vector3(TRACK[0].x, 0.4, TRACK[0].y + 0.5)],
			["GOAL", Color("#e0a020"), _zone_center(Cups.HALLS.size() - 1) + Vector3(-1.4, 3.4, -1.2)]]:
		var label := Control.new()
		label.size = Vector2(120, 44)
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var text: String = spec[0]
		var tint: Color = spec[1]
		label.draw.connect(func() -> void:
			Smooth.rounded_rect(label, Rect2(Vector2(10, 4), Vector2(100, 36)), 10, tint.darkened(0.3))
			Smooth.rounded_rect(label, Rect2(Vector2(10, 0), Vector2(100, 36)), 10, tint)
			ScreenKit.centered_text(label, text, Vector2(60, 18), 22, Color.WHITE, UiTheme.display_font())
		)
		add_child(label)
		_labels.append([label, spec[2]])
	_pawn = Node3D.new()
	_world.add_child(_pawn)
	var body := _mesh(Meshes3D.pawn(), _mat(Color("#3b74c4"), 0.18), Vector3.ZERO)
	body.reparent(_pawn, false)
	body.scale = Vector3.ONE * 1.6
	var crown := _mat(Color("#e0a020"), 0.28, 0.85)
	var band := CylinderMesh.new()
	band.top_radius = 0.2
	band.bottom_radius = 0.18
	band.height = 0.14
	var cap := _mesh(band, crown, Vector3(0, 1.38, 0))
	cap.reparent(_pawn, false)
	_halo = _mesh(QuadMesh.new(), _halo_material(), Vector3.ZERO, Vector3(-90, 0, 0))
	(_halo.mesh as QuadMesh).size = Vector2(4.2, 4.2)


func _move_pawn() -> void:
	var index := _index_of(here)
	if _pawn == null or index < 0:
		return
	var center := _zone_center(index)
	var lane := Vector3(clampf(center.x, -4.4, 4.4), 0.0, ROWS[index / 2])
	var target := Vector3(lane.x, _ground_at(Vector2(lane.x, lane.z)) + 0.12, lane.z)
	_pawn.set_meta("rest", target.y)
	if _pawn.position == Vector3.ZERO:
		_pawn.position = target
	else:
		create_tween().tween_property(_pawn, "position", target, 0.5).set_trans(Tween.TRANS_CUBIC)


# ---------- markers ----------

func _draw_badge(badge: Control, index: int, id: String) -> void:
	var state: String = states.get(id, "locked")
	var chosen := id == selected
	var c := Vector2(badge.size.x / 2.0, 40)
	var r := 32.0 if chosen else 27.0
	# A little pointer down to the zone, then the disc and the name pill.
	Smooth.polygon(badge, PackedVector2Array([c + Vector2(-9, r - 4), c + Vector2(9, r - 4), c + Vector2(0, r + 10)]), Color(0, 0, 0, 0.35))
	if chosen:
		Smooth.circle(badge, c, r + 6, Palette.GOLD)
	var fill := Palette.GOLD if state == "won" else (Color.WHITE if state == "open" else Color("#55555a"))
	Smooth.circle(badge, c + Vector2(0, 3), r, fill.darkened(0.3))
	Smooth.circle(badge, c, r, fill)
	match state:
		"won":
			Icon.paint(badge, "crown", Rect2(c - Vector2(r, r) * 0.6, Vector2(r, r) * 1.2), Palette.ON_GOLD)
		"open":
			ScreenKit.centered_text(badge, str(index + 1), c, int(r * 1.05), Color("#1c1c1e"), UiTheme.display_font())
		_:
			Icon.paint(badge, "lock", Rect2(c - Vector2(r, r) * 0.5, Vector2(r, r)), Color(1, 1, 1, 0.85))
	var title: String = ArenaZones.zone(id).title
	var font := UiTheme.display_font()
	var width := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 22.0
	var pill := Rect2(Vector2((badge.size.x - width) / 2.0, 82), Vector2(width, 30))
	Smooth.rounded_rect(badge, pill, 15, Color(0.08, 0.08, 0.09, 0.82) if not chosen else Palette.GOLD)
	ScreenKit.centered_text(badge, title, pill.get_center(), 19, Color.WHITE if not chosen else Palette.ON_GOLD, font)


func _place_overlays() -> void:
	for i in Cups.HALLS.size():
		var badge: Control = _badges[Cups.HALLS[i].id]
		var at := _screen(_zone_center(i) + Vector3(0, 2.9, -1.2))
		badge.position = at - Vector2(badge.size.x / 2.0, 72)
		badge.modulate.a = clampf(_intro * 2.0 - 1.0 - i * 0.06, 0.0, 1.0)
	for entry in _labels:
		var label: Control = entry[0]
		label.position = _screen(entry[1]) - label.size / 2.0
		label.modulate.a = clampf(_intro * 2.0 - 1.0, 0.0, 1.0)


# ---------- geometry ----------

func _zone_center(index: int) -> Vector3:
	var row: int = index / 2
	# The track snakes, so odd rows run right to left.
	var column := index % 2 if row % 2 == 0 else 1 - index % 2
	return Vector3(COLUMNS[column], BASE_TOP + 0.25 + TERRACE * index, ROWS[row])


func _index_of(hall_id: String) -> int:
	for i in Cups.HALLS.size():
		if Cups.HALLS[i].id == hall_id:
			return i
	return -1


## The height of the terrace under a point of the platform.
func _ground_at(p: Vector2) -> float:
	var row := clampi(int(round((ROWS[0] - p.y) / ZONE_SIZE.y)), 0, ROWS.size() - 1)
	var column := 0 if p.x < 0.0 else 1
	var index := row * 2 + (column if row % 2 == 0 else 1 - column)
	return _zone_center(index).y


func _screen(world: Vector3) -> Vector2:
	return _camera.unproject_position(_world.transform * world)


## Fits the whole platform on screen, swooping in from high above on arrival
## and swaying gently after.
func _frame_camera() -> void:
	if _camera == null or size.x <= 0.0 or size.y <= 0.0:
		return
	var t := ease(_intro, 0.4)
	var pitch := deg_to_rad(lerpf(74.0, PITCH, t))
	var aspect := size.x / size.y
	var half := tan(deg_to_rad(FOV) / 2.0)
	var width := ZONE_SIZE.x * 2.0 + 1.4
	var depth := ZONE_SIZE.y * 4.0 + 2.0
	var by_width := width / 2.0 / (half * aspect)
	var by_height := (depth * sin(pitch) + 4.5 * cos(pitch)) / 2.0 / half
	var distance := maxf(by_width, by_height) * 1.04 * lerpf(1.5, 1.0, t)
	var target := Vector3(0, 1.2, 0.2)
	_camera.position = target + Vector3(0, sin(pitch), cos(pitch)) * distance
	_camera.look_at(target)
	_world.rotation.y = 0.035 * sin(_time * 0.35)


# ---------- helpers ----------

func _mesh(shape: Mesh, material: Material, at := Vector3.ZERO, degrees := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = material
	node.position = at
	node.rotation_degrees = degrees
	_world.add_child(node)
	return node


func _mat(color: Color, roughness := 0.4, metallic := 0.0) -> StandardMaterial3D:
	var key := "%s:%s:%s" % [color.to_html(), roughness, metallic]
	if not _materials.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = roughness
		m.metallic = metallic
		_materials[key] = m
	return _materials[key]


## A soft golden ring lying on the selected zone.
func _halo_material() -> StandardMaterial3D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.6, 0.74, 0.86, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.05), Color(1, 1, 1, 1), Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.albedo_texture = texture
	m.albedo_color = Color("#ffc400")
	return m
