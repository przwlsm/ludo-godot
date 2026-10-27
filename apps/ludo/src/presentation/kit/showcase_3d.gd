class_name Showcase3D
extends SubViewportContainer
## A live 3D showpiece in the UI (the pawn on its pedestal, a throne): lit like
## a product shot on a transparent background, turning slowly and floating.
## Drag sideways to spin it; it keeps the spin and eases back to its idle turn.
## Off screen it can be frozen on its last frame (set_live) to save the phone
## the work.

## The model to show; its foot at the origin.
var model: Node3D
## Camera distance and the height it looks at, in model units.
var distance := 4.0
var look_height := 1.0
## The back light's colour: a hall's accent rims its throne.
var rim_color := Color("#d8ffe8")
var _viewport: SubViewport
var _turntable: Node3D
var _spin := 0.35
var _drag_from := -1.0
var _time := 0.0
var _live := true
## Frames still to draw before a showpiece that is not live holds still.
var _hold := 0


func _init(p_model: Node3D, p_distance := 4.0, p_look_height := 1.0) -> void:
	model = p_model
	distance = p_distance
	look_height = p_look_height
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_viewport = SubViewport.new()
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_4X
	add_child(_viewport)
	var environment := Environment.new()
	environment.background_mode = Environment.BG_CLEAR_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.95, 0.97, 0.95)
	environment.ambient_light_energy = 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = environment
	_viewport.add_child(world)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, -35, 0)
	key.light_color = Color("#fff4e2")
	key.light_energy = 1.2
	_viewport.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-20, 150, 0)
	rim.light_color = rim_color
	rim.light_energy = 0.7
	_viewport.add_child(rim)
	var camera := Camera3D.new()
	camera.fov = 30
	_viewport.add_child(camera)
	camera.look_at_from_position(Vector3(0, look_height + distance * 0.32, distance), Vector3(0, look_height, 0))
	_turntable = Node3D.new()
	_viewport.add_child(_turntable)
	# A three-quarter view to start, the way a showpiece is photographed.
	_turntable.rotation.y = -0.45
	_turntable.add_child(model)
	set_live(_live)


## Live: turning every frame. Not live: a few more frames (so a new one is
## drawn at its real size), then held still.
func set_live(on: bool) -> void:
	_live = on
	_hold = 4
	set_process(true)
	if _viewport != null:
		_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func _process(delta: float) -> void:
	if not _live:
		_hold -= 1
		if _hold <= 0:
			_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
			set_process(false)
		return
	_time += delta
	if _drag_from < 0.0:
		_spin = lerpf(_spin, 0.35, minf(1.0, delta * 1.5))
	_turntable.rotation.y += _spin * delta
	if not App.preferences.get_flag("reduced_motion"):
		_turntable.position.y = 0.06 * sin(_time * 1.6)


func _gui_input(event: InputEvent) -> void:
	var tap := event as InputEventMouseButton
	if tap != null and tap.button_index == MOUSE_BUTTON_LEFT:
		_drag_from = tap.position.x if tap.pressed else -1.0
	var motion := event as InputEventMouseMotion
	if motion != null and _drag_from >= 0.0:
		var dx := motion.position.x - _drag_from
		_drag_from = motion.position.x
		_turntable.rotation.y += dx * 0.012
		_spin = clampf(dx * 0.6, -8.0, 8.0)
		accept_event()
