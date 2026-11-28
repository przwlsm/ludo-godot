class_name VillageLife
extends Control
## The village scene coming alive as it is restored: one panda strolls the
## path for each restored building (up to MAX_PANDAS), stopping to look
## around, nap or wave; fireflies drift and twinkle, more as the village
## grows. Tap a panda and it cheers. Reduced motion keeps everyone still.

const MAX_PANDAS := 4
const PANDA := 96.0
## The path, as a fraction of the scene's height (panda feet).
const GROUND := 0.6
const SPEED := 46.0
const FIREFLIES_BASE := 6
const FIREFLIES_PER_BUILDING := 4

var _walkers: Array[Dictionary] = []  # {view, x, target, wait, dir, step}
var _flies: Array[Dictionary] = []  # {pos, phase, speed}
var _rng := RandomNumberGenerator.new()  # looks only, never game logic
var _time := 0.0
var _still := false


func _init(restored: int, outfit: String) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_rng.randomize()
	for i in mini(restored, MAX_PANDAS):
		var view := PieceView.new(App.piece_set(), outfit) if App.piece_set() != null else null
		if view == null:
			break
		view.size = Vector2(PANDA, PANDA)
		view.pivot_offset = Vector2(PANDA / 2.0, PANDA)
		view.mouse_filter = Control.MOUSE_FILTER_STOP
		view.accessibility_name = "A village panda"
		view.gui_input.connect(_on_panda_input.bind(view))
		add_child(view)
		_walkers.append({"view": view, "x": -1.0, "target": 0.0, "wait": _rng.randf_range(0.2, 2.5), "dir": 1.0, "step": _rng.randf() * TAU})
	for i in FIREFLIES_BASE + restored * FIREFLIES_PER_BUILDING:
		_flies.append({"pos": Vector2(_rng.randf(), _rng.randf_range(0.08, 0.62)), "phase": _rng.randf() * TAU, "speed": _rng.randf_range(0.6, 1.4)})


func _ready() -> void:
	_still = UiFeedback.reduced_motion()
	resized.connect(_place_all)
	_place_all.call_deferred()


func _place_all() -> void:
	var lane := maxf(1.0, size.x - PANDA - 40.0)
	for i in _walkers.size():
		var walker: Dictionary = _walkers[i]
		if walker.x < 0.0:
			walker.x = 20.0 + lane * (i + 0.5) / _walkers.size()
			walker.target = walker.x
		_put(walker)


func _process(delta: float) -> void:
	if _still or size.x <= 0.0:
		return
	_time += delta
	for walker in _walkers:
		_walk(walker, delta)
	queue_redraw()


func _walk(walker: Dictionary, delta: float) -> void:
	var view: PieceView = walker.view
	if walker.wait > 0.0:
		walker.wait -= delta
		if walker.wait <= 0.0:
			# Off again, somewhere along the path.
			walker.target = _rng.randf_range(20.0, maxf(21.0, size.x - PANDA - 20.0))
			walker.dir = signf(walker.target - walker.x) if walker.target != walker.x else 1.0
			view.mood = "calm"
		return
	var gap: float = walker.target - walker.x
	if absf(gap) < 2.0:
		walker.wait = _rng.randf_range(1.5, 5.0)
		view.mood = ["calm", "calm", "hi", "sleepy", "yay"][_rng.randi() % 5]
		view.rotation = 0.0
		_put(walker)
		return
	walker.x += signf(gap) * minf(absf(gap), SPEED * delta)
	walker.step += delta * 9.0
	_put(walker)


## Feet on the path, a little hop and sway while walking, facing the way it goes.
func _put(walker: Dictionary) -> void:
	var view: PieceView = walker.view
	var hop := absf(sin(walker.step)) * 7.0 if walker.wait <= 0.0 else 0.0
	view.position = Vector2(walker.x, size.y * GROUND - PANDA - hop)
	view.scale = Vector2(walker.dir, 1.0)
	view.rotation = sin(walker.step) * 0.05 if walker.wait <= 0.0 else 0.0


func _on_panda_input(event: InputEvent, view: PieceView) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		view.cheer()
		UiFeedback.play("panda", -8.0, _rng.randf_range(1.05, 1.2))
		view.accept_event()


func _draw() -> void:
	for fly in _flies:
		var drift := Vector2(sin(_time * 0.4 * fly.speed + fly.phase) * 0.03, cos(_time * 0.3 * fly.speed + fly.phase) * 0.025)
		var point := Vector2((fly.pos.x + drift.x) * size.x, (fly.pos.y + drift.y) * size.y)
		var glow := 0.35 + 0.65 * maxf(0.0, sin(_time * 1.7 * fly.speed + fly.phase))
		if _still:
			glow = 0.6
		Smooth.circle(self, point, 9.0, Color(1.0, 0.85, 0.4, 0.12 * glow))
		Smooth.circle(self, point, 3.4, Color(1.0, 0.93, 0.6, 0.85 * glow))
