class_name MusicboxModel
extends Node3D
## The movement, part by part, to the measured layout. Centimetres; zero is the
## middle of the bedplate's upper side. See docs/musicbox-plan.md.

const METAL := preload("res://src/presentation/draw/studio_metal.gdshader")
const GROUND := preload("res://src/presentation/musicbox/musicbox_ground.gdshader")
const DRUM := 0.65
const AXLE_HIGH := 0.5
const COMB_HIGH := 0.5
const PITCH := 0.0906
const TIPS_Y := 24.6  # mm, as in the plan's table
const PLATE_Y := 6.4
const LIFTS := 0.055  # cm a pin raises a tooth
const LIFTS_FOR := 0.012  # turns before it lets go

var _paints := {}
var _wood := ShaderMaterial.new()
var _plate := ShaderMaterial.new()
var _drum := Node3D.new()
var _pins := MultiMeshInstance3D.new()
var _dimples := MultiMeshInstance3D.new()
var _key := Node3D.new()
var _teeth: Array[Node3D] = []
var _tooth_long := PackedFloat32Array()
var _fly := ShaderMaterial.new()
var _pinned: MusicboxSpec


func _init(mirror: Texture2D) -> void:
	_make("plastic", Color("#1B1C1F"), 0.0, 0.34)
	_make("gear", Color("#232427"), 0.0, 0.22)
	_make("silver", Color("#C9CCD1"), 1.0, 0.13)
	_make("turned", Color("#C9CCD1"), 1.0, 0.13, 0.4)
	_make("comb", Color("#8B8E94"), 1.0, 0.26)
	_make("cast", Color("#A7AAAE"), 1.0, 0.40)
	_make("slot", Color("#2A2B2E"), 1.0, 0.5)
	_make("body", Color("#D8B36A"), 1.0, 0.20)
	_make("pin", Color("#E4E0D4"), 1.0, 0.12)
	_make("key", Color("#D9B25C"), 1.0, 0.09)
	for paint: ShaderMaterial in [_wood, _plate]:
		paint.shader = GROUND
		paint.set_shader_parameter("studio", mirror)
	_wood.set_shader_parameter("is_wood", true)
	_wood.set_shader_parameter("wood", preload("res://assets/tray/wood.png"))
	_plate.set_shader_parameter("colour", Solid.light_of(Color("#B4B7BB")))
	_fly.shader = preload("res://src/presentation/musicbox/musicbox_fly.gdshader")
	Solid.part(self, Solid.slab(Vector2(3.05, 3.75), 0.55, -1.25, -0.40, 0.10), _wood)
	Solid.part(self, Solid.slab(Vector2(2.475, 2.15), 0.65, -0.40, 0.0, 0.05), _plate)
	_build_case()
	_build_drum()
	_build_comb()
	_build_small()
	_build_key()


## From the plan's millimetres to the model.
static func spot(x: float, y: float, high: float) -> Vector3:
	return Vector3((x - 25.25) * 0.1, high * 0.1, (21.5 - y) * 0.1)


func wear(look: Dictionary) -> void:
	_tint("body", SafeRead.color(look, "body", Color.GOLD))
	_tint("key", SafeRead.color(look, "key", Color.GOLD))
	_wood.set_shader_parameter("colour", Solid.light_of(SafeRead.color(look, "wood", Color.BROWN)))


func show_toy(toy: MusicboxToy) -> void:
	if toy.spec != _pinned:
		_pinned = toy.spec
		_set_pins()
	_drum.rotation.x = -toy.state.place * TAU
	_key.rotation.y = -toy.state.key
	for i in _teeth.size():
		# Lifted by the coming pin, then let go: it trembles too fast to follow.
		var after := toy.rang[i]
		_teeth[i].rotation.x = 0.012 * exp(-after * 9.0) * sin(after * 260.0)
	if toy.state.speed > 0.0:
		for i in _pinned.pin_at.size():
			var ahead := fposmod(_pinned.pin_at[i] - toy.state.place, 1.0)
			if ahead < LIFTS_FOR:
				var tooth := _pinned.pin_tooth[i]
				_teeth[tooth].rotation.x = (1.0 - ahead / LIFTS_FOR) * LIFTS / _tooth_long[tooth]
	_fly.set_shader_parameter("runs", toy.state.speed * _pinned.turn)
	_fly.set_shader_parameter("angle", fposmod(toy.state.place * 874.0, 1.0) * TAU)
	for paint: ShaderMaterial in _paints.values() + [_wood, _plate]:
		paint.set_shader_parameter("tilt", toy.lean)
		paint.set_shader_parameter("dark", toy.dark)


func _make(part: String, colour: Color, metal: float, rough: float, marks := 0.0) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = METAL
	paint.set_shader_parameter("is_metal", metal)
	paint.set_shader_parameter("rough", rough)
	paint.set_shader_parameter("marks", marks)
	_paints[part] = paint
	_tint(part, colour)


func _tint(part: String, colour: Color) -> void:
	_paints[part].set_shader_parameter("colour", Solid.light_of(colour))


func _build_case() -> void:
	var case_at := spot(12.5, 32.0, 0.0)
	Solid.part(self, Solid.turned([[1.24, 0.05], [1.24, 1.52], [1.20, 1.61], [1.10, 1.65], [0.42, 1.65], [0.40, 1.60], [0.0, 1.60]], 72), _paints.plastic, case_at)
	Solid.part(self, Solid.hoop(0.98, 0.022), _paints.plastic, case_at + Vector3(0.0, 1.65, 0.0))
	# The governor's cap grows out of the case; under it the fly.
	Solid.part(self, Solid.slab(Vector2(0.64, 1.02), 0.62, 1.10, 1.50, 0.07), _paints.plastic, spot(12.2, 15.2, 0.0))
	Solid.part(self, Solid.turned([[0.40, 1.50], [0.40, 1.55], [0.36, 1.58], [0.0, 1.58]], 40), _paints.plastic, spot(12.2, 11.3, 0.0))
	Solid.part(self, Solid.turned([[0.12, 1.58], [0.12, 1.61], [0.09, 1.63], [0.0, 1.63]], 24), _paints.silver, spot(12.2, 11.3, 0.0))
	for x: float in [7.6, 16.8]:
		Solid.part(self, Solid.slab(Vector2(0.10, 0.42), 0.09, 1.50, 1.54, 0.03), _paints.plastic, spot(x, 18.0, 0.0))
	Solid.part(self, Solid.slab(Vector2(0.42, 0.34), 0.12, 0.05, 1.15, 0.06), _paints.plastic, spot(20.5, 19.5, 0.0))
	Solid.part(self, Solid.turned([[0.065, 0.0], [0.065, 1.1]], 12), _paints.silver, spot(12.2, 11.3, 0.0))
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * 1.9
	Solid.part(self, disc, _fly, spot(12.2, 11.3, 9.5))
	# The case's two feet and their screws.
	for foot: Vector2 in [Vector2(19.7, 41.0), Vector2(2.9, 20.2)]:
		Solid.part(self, Solid.turned([[0.29, 0.0], [0.29, 0.55], [0.26, 0.60], [0.0, 0.60]], 32), _paints.plastic, spot(foot.x, foot.y, 0.0))
		_screw(spot(foot.x, foot.y, 6.0), 0.17)


func _build_drum() -> void:
	_drum.position = spot(0.0, 31.1, AXLE_HIGH * 10.0)
	_drum.position.x = 0.0
	add_child(_drum)
	var inside := Node3D.new()
	inside.rotation.z = -PI / 2.0  # up becomes along the cylinder
	_drum.add_child(inside)
	var x := func(mm: float) -> float: return (mm - 25.25) * 0.1
	Solid.part(inside, Solid.turned([[DRUM, x.call(26.8)], [DRUM, x.call(44.1)]], 72), _paints.body)
	Solid.part(inside, Solid.turned([[0.0, x.call(44.1)], [0.765, x.call(44.1)], [0.765, x.call(45.7)], [0.72, x.call(45.9)], [0.0, x.call(45.9)]], 64), _paints.gear)
	Solid.part(inside, Solid.turned([[0.0, x.call(25.1)], [0.775, x.call(25.1)], [0.775, x.call(26.6)], [0.70, x.call(26.8)], [0.60, x.call(26.8)]], 64), _paints.gear)
	Solid.part(inside, Solid.turned([[0.0, x.call(23.5)], [0.86, x.call(23.5)], [0.86, x.call(25.1)], [0.0, x.call(25.1)]], 64), _paints.gear)
	var cogs := MultiMesh.new()
	cogs.transform_format = MultiMesh.TRANSFORM_3D
	cogs.mesh = Solid.box(Vector3(0.15, 0.10, 0.062))
	cogs.instance_count = 46
	for i in 46:
		var turn := Basis(Vector3.RIGHT, TAU * i / 46.0)
		cogs.set_instance_transform(i, Transform3D(turn, turn * Vector3(x.call(24.3), 0.89, 0.0)))
	_many(cogs, _paints.gear, MultiMeshInstance3D.new())
	_many(MultiMesh.new(), _paints.pin, _pins)
	_many(MultiMesh.new(), _paints.slot, _dimples)


func _many(all: MultiMesh, paint: Material, node: MultiMeshInstance3D) -> void:
	node.multimesh = all
	node.material_override = paint
	_drum.add_child(node)


## A pin lies under the tip of its tooth just as the note sounds.
func _set_pins() -> void:
	var pins := MultiMesh.new()
	pins.transform_format = MultiMesh.TRANSFORM_3D
	pins.mesh = Solid.turned([[0.036, -0.02], [0.030, 0.02], [0.022, 0.052], [0.012, 0.060], [0.0, 0.060]], 10)
	pins.instance_count = _pinned.pin_at.size()
	var dimples := MultiMesh.new()
	dimples.transform_format = MultiMesh.TRANSFORM_3D
	dimples.mesh = Solid.hoop(0.050, 0.008)
	dimples.instance_count = pins.instance_count
	for i in pins.instance_count:
		# The comb's tips are on the side towards the player, at the axle's height;
		# that side of the cylinder comes up from below.
		var turn := Basis(Vector3.RIGHT, PI / 2.0 + _pinned.pin_at[i] * TAU)
		var along := Vector3(_tooth_x(_pinned.pin_tooth[i]), 0.0, 0.0)
		pins.set_instance_transform(i, Transform3D(turn, along + turn * Vector3(0.0, DRUM, 0.0)))
		dimples.set_instance_transform(i, Transform3D(turn, along + turn * Vector3(0.0, DRUM - 0.003, 0.0)))
	_pins.multimesh = pins
	_dimples.multimesh = dimples


func _tooth_x(tooth: int) -> float:
	return (27.2 - 25.25) * 0.1 + PITCH * (tooth + 0.5)


func _build_comb() -> void:
	const THICK := 0.085
	var wide := PITCH * MusicboxSpec.TEETH
	var back := 0.8
	Solid.part(self, Solid.box(Vector3(wide, THICK, (PLATE_Y - back) * 0.1)), _paints.comb, Vector3(_tooth_x(0) - PITCH * 0.5 + wide * 0.5, COMB_HIGH - THICK * 0.5, spot(0.0, (PLATE_Y + back) * 0.5, 0.0).z))
	# The block it is screwed to.
	Solid.part(self, Solid.box(Vector3(wide - 0.02, COMB_HIGH - THICK, 0.95)), _paints.cast, Vector3(_tooth_x(0) - PITCH * 0.5 + wide * 0.5, (COMB_HIGH - THICK) * 0.5, spot(0.0, 5.6, 0.0).z))
	for i in MusicboxSpec.TEETH:
		var free := lerpf(17.8, 12.9, i / float(MusicboxSpec.TEETH - 1))
		var root := TIPS_Y - free
		var fill := (root - PLATE_Y) * 0.1
		if fill > 0.005:
			Solid.part(self, Solid.box(Vector3(PITCH + 0.0005, THICK, fill)), _paints.comb, Vector3(_tooth_x(i), COMB_HIGH - THICK * 0.5, spot(0.0, (root + PLATE_Y) * 0.5, 0.0).z))
		var tooth := Node3D.new()
		tooth.position = Vector3(_tooth_x(i), COMB_HIGH, spot(0.0, root, 0.0).z)
		add_child(tooth)
		Solid.part(tooth, Solid.box(Vector3(PITCH * 0.70, THICK * 0.8, free * 0.1)), _paints.comb, Vector3(0.0, -THICK * 0.4, -free * 0.05))
		_teeth.append(tooth)
		_tooth_long.append(free * 0.1)
	_screw(spot(31.0, 4.4, COMB_HIGH * 10.0), 0.29)
	_screw(spot(40.1, 7.3, COMB_HIGH * 10.0), 0.29)


## A round head with a cross in it.
func _screw(at: Vector3, wide: float) -> void:
	Solid.part(self, Solid.turned([[wide, 0.0], [wide, 0.03], [wide * 0.88, 0.075], [wide * 0.5, 0.112], [0.0, 0.122]], 40), _paints.turned, at)
	for turn: float in [0.5, 0.5 + PI / 2.0]:
		var slot := Solid.part(self, Solid.box(Vector3(wide * 1.05, 0.02, wide * 0.22)), _paints.slot, at + Vector3(0.0, 0.108, 0.0))
		slot.rotation.y = turn


func _build_small() -> void:
	for hole: Vector2 in [Vector2(30.6, 40.0), Vector2(3.8, 13.4), Vector2(24.4, 2.6), Vector2(47.0, 14.8)]:
		Solid.part(self, Solid.turned([[0.21, 0.0], [0.20, 0.012], [0.165, 0.012], [0.155, 0.004]], 28), _paints.silver, spot(hole.x, hole.y, 0.0))
		Solid.part(self, Solid.turned([[0.158, 0.006], [0.0, 0.006]], 28), _paints.slot, spot(hole.x, hole.y, 0.0))
	for stud: Vector2 in [Vector2(35.4, 40.4), Vector2(43.0, 40.2)]:
		Solid.part(self, Solid.turned([[0.12, 0.0], [0.12, 0.10], [0.09, 0.13], [0.0, 0.13]], 24), _paints.silver, spot(stud.x, stud.y, 0.0))
	# The cylinder's bearing.
	Solid.part(self, Solid.slab(Vector2(0.20, 0.55), 0.10, 0.0, 0.42, 0.05), _paints.cast, spot(47.9, 31.1, 0.0))
	var pin := Solid.part(self, Solid.turned([[0.0, -0.21], [0.23, -0.21], [0.26, -0.17], [0.26, 0.17], [0.23, 0.21], [0.0, 0.21]], 32), _paints.silver, spot(48.0, 31.1, AXLE_HIGH * 10.0))
	pin.rotation.z = -PI / 2.0


## A butterfly key on the spring's shaft, above the case where a finger can turn it.
func _build_key() -> void:
	_key.position = spot(12.5, 32.0, 0.0)
	add_child(_key)
	Solid.part(_key, Solid.turned([[0.24, 1.62], [0.27, 1.66], [0.27, 1.80], [0.20, 1.86], [0.17, 1.95], [0.17, 2.40], [0.13, 2.62], [0.0, 2.68]], 36), _paints.key)
	for side: float in [-1.0, 1.0]:
		var wing := Solid.part(_key, Solid.hoop(0.40, 0.095), _paints.key, Vector3(0.52 * side, 2.52, 0.0))
		wing.rotation.x = PI / 2.0
		wing.scale = Vector3(1.12, 0.75, 1.0)
