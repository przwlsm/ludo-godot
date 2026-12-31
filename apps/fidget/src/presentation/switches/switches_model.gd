class_name SwitchesModel
extends Node3D
## The panel and its six switches, part by part, to the sizes in
## docs/switches-plan.md. Centimetres; zero is the middle of the panel's face.

const METAL := preload("res://src/presentation/draw/studio_metal_painted.gdshader")
const THROW := 0.227  # rad a lever leans each side
const ROCKS := 0.245
const OPENS := 1.13
const THICK := 0.30
const LAMPS: Array[Vector3] = [Vector3(-0.50, 0.0, 0.20), Vector3(-0.30, 0.0, -3.0)]
## The knob chooses the lamps' colour; the first is the look's own.
const COLOURS: Array[Color] = [Color.WHITE, Color("#7CFFB0"), Color("#8FC6FF"), Color("#FF8FB8")]

var _mirror: Texture2D
var _paints := {}
var _panel := ShaderMaterial.new()
var _cover_paint := ShaderMaterial.new()
var _lamps: Array[ShaderMaterial] = []
var _levers: Array[Node3D] = []
var _rocker := Node3D.new()
var _cover := Node3D.new()
var _knob := Node3D.new()
var _button := Node3D.new()
var _key := Node3D.new()
var _glow := Color.ORANGE
var _lit := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])


func _init(mirror: Texture2D) -> void:
	_mirror = mirror
	_make("chrome", Color("#C9CCD1"), 1.0, 0.07)
	_make("nut", Color("#B7BABF"), 1.0, 0.13)
	_make("satin", Color("#C4C7CB"), 1.0, 0.20, 0.45)
	_make("dark", Color("#17181A"), 0.0, 0.30)
	_make("plate", Color("#0E0F10"), 0.0, 0.5)
	_make("slot", Color("#1E1F21"), 1.0, 0.5)
	_make("gold", Color("#D8AE5E"), 1.0, 0.14)
	_make("mark", Color("#15161A"), 0.0, 0.5)
	_make("rocker", Color("#1A1B1E"), 0.0, 0.26)
	_make("rotary", Color("#1B1A1C"), 0.0, 0.07)
	_make("key", Color("#E6E3DA"), 0.0, 0.34)
	_panel.shader = preload("res://src/presentation/switches/switches_panel.gdshader")
	_panel.set_shader_parameter("studio", mirror)
	_panel.set_shader_parameter("brushed", preload("res://assets/lighter/brushed.png"))
	_cover_paint.shader = preload("res://src/presentation/switches/switches_cover.gdshader")
	var ground := ShaderMaterial.new()
	ground.shader = preload("res://src/presentation/draw/soft_ground.gdshader")
	ground.set_shader_parameter("half_shape", Vector2(3.1, 5.8))
	ground.set_shader_parameter("corner", 0.4)
	ground.set_shader_parameter("aside", Vector2(0.16, 0.22))
	ground.set_shader_parameter("soft", 0.75)
	ground.set_shader_parameter("ends", Vector2(3.95, 6.9))
	var table := PlaneMesh.new()
	table.size = Vector2(8.0, 14.0)
	Solid.part(self, table, ground, Vector3(0.0, -THICK, 0.0))
	Solid.part(self, Solid.framed(SwitchesToy.PANEL * 100.0, 0.40, [[0.0, -THICK], [0.0, -0.05], [-0.015, -0.015], [-0.05, 0.0]]), _panel)
	Solid.part(self, Solid.net(SwitchesToy.PANEL * 100.0 - Vector2.ONE * 0.05, 0.35, 0.13), _panel)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_screw(Vector3(2.78 * x, 0.0, 5.48 * z), 0.6 + x * 0.9 + z * 0.35)
	_add_lever(_at(SwitchesSpec.Part.TOGGLE), 0.0)
	_add_lever(_at(SwitchesSpec.Part.LEVER), 0.08)
	_build_cover()
	_build_rocker()
	_build_button()
	_build_key()
	_build_rotary()
	for at in LAMPS:
		Solid.part(self, Solid.turned([[0.27, 0.0], [0.27, 0.07], [0.23, 0.11], [0.19, 0.11]], 32), _paints.chrome, at)
		_add_lamp(self, Solid.turned([[0.19, 0.06], [0.18, 0.15], [0.14, 0.22], [0.08, 0.26], [0.0, 0.275]], 28), at)
	# I and O beside the plain toggle.
	Solid.part(self, Solid.box(Vector3(0.05, 0.004, 0.26)), _paints.mark, Vector3(-2.80, 0.002, -0.42))
	var circle := Solid.part(self, Solid.hoop(0.11, 0.024), _paints.mark, Vector3(-2.80, 0.0, 0.82))
	circle.scale.y = 0.1


func wear(look: Dictionary) -> void:
	_panel.set_shader_parameter("colour", Solid.light_of(SafeRead.color(look, "body", Color.GRAY)))
	_panel.set_shader_parameter("is_metal", SafeRead.float_in(look, "metal", 1.0, 0.0, 1.0))
	for part: String in ["rotary", "rocker", "key"]:
		_tint(part, SafeRead.color(look, part, Color.GRAY))
	# Marks that can be read on this panel.
	var below := Solid.light_of(SafeRead.color(look, "body", Color.GRAY)) * 0.75
	for part: String in ["chrome", "nut", "satin", "rotary", "rocker", "key"]:
		_paints[part].set_shader_parameter("below", below)
	_tint("mark", Color("#D9D6CC") if SafeRead.color(look, "body", Color.GRAY).get_luminance() < 0.3 else Color("#15161A"))
	_cover_paint.set_shader_parameter("colour", Solid.light_of(SafeRead.color(look, "cover", Color.RED)))
	_glow = SafeRead.color(look, "glow", Color.ORANGE)


func show_toy(toy: SwitchesToy, seconds: float) -> void:
	var state := toy.state
	var tips := PackedVector2Array()
	for i in 2:
		var lean := THROW * state.snaps[i].at
		_levers[i].rotation.x = -lean
		tips.append(Vector2(_levers[i].position.x, _levers[i].position.z - sin(lean) * 1.8))
	_rocker.rotation.z = -ROCKS * state.snaps[SwitchesSpec.Part.ROCKER].at
	var open := (state.snaps[SwitchesSpec.Part.COVER].at + 1.0) * 0.5
	_cover.rotation.x = -OPENS * open
	var rotary := state.snaps[SwitchesSpec.Part.ROTARY]
	_knob.rotation.y = PI * 0.5 - (rotary.turns + (rotary.at + 1.0) * 0.5) * PI * 0.5
	_button.position.y = -state.button.deep * 100.0
	_key.position.y = -state.key.deep * 100.0
	# A filament needs a moment to light up and to go out.
	var goals := [SwitchesSpec.Part.TOGGLE, SwitchesSpec.Part.LEVER, SwitchesSpec.Part.BUTTON, SwitchesSpec.Part.ROCKER]
	var choice := COLOURS[rotary.turns % COLOURS.size()]
	var glow := Solid.light_of(_glow if choice == Color.WHITE else choice)
	for i in _lit.size():
		var goal := 1.0 if state.is_on(goals[i]) else 0.0
		_lit[i] = lerpf(_lit[i], goal, 1.0 - exp(-seconds * (28.0 if goal > 0.5 else 14.0)))
	for i in _lamps.size():
		_lamps[i].set_shader_parameter("lit_up", _lit[[2, 3, 0, 1][i]])
		_lamps[i].set_shader_parameter("glow", glow)
	_panel.set_shader_parameter("glow", glow)
	_panel.set_shader_parameter("tips", tips)
	_panel.set_shader_parameter("cover", open)
	var button := _at(SwitchesSpec.Part.BUTTON)
	_panel.set_shader_parameter("lamps", PackedVector4Array([Vector4(LAMPS[0].x, LAMPS[0].z, 0.22, _lit[0]), Vector4(LAMPS[1].x, LAMPS[1].z, 0.22, _lit[1]), Vector4(button.x, button.z, 1.08, _lit[2] * 0.6)]))
	for paint: ShaderMaterial in _paints.values() + _lamps + [_panel, _cover_paint]:
		paint.set_shader_parameter("tilt", toy.lean)
		paint.set_shader_parameter("dark", toy.dark)


static func _at(part: SwitchesSpec.Part) -> Vector3:
	return Vector3(SwitchesToy.PLACES[part].x, 0.0, -SwitchesToy.PLACES[part].y) * 100.0


func _make(part: String, colour: Color, metal: float, rough: float, marks := 0.0) -> void:
	var paint := ShaderMaterial.new()
	paint.shader = METAL
	paint.set_shader_parameter("studio", _mirror)
	paint.set_shader_parameter("is_metal", metal)
	paint.set_shader_parameter("rough", rough)
	paint.set_shader_parameter("marks", marks)
	_paints[part] = paint
	_tint(part, colour)


func _tint(part: String, colour: Color) -> void:
	_paints[part].set_shader_parameter("colour", Solid.light_of(colour))


func _add_lamp(under: Node3D, mesh: Mesh, at := Vector3.ZERO) -> MeshInstance3D:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://src/presentation/switches/switches_lamp.gdshader")
	_lamps.append(paint)
	return Solid.part(under, mesh, paint, at)


func _screw(at: Vector3, turned: float) -> void:
	Solid.part(self, Solid.turned([[0.21, 0.0], [0.21, 0.02], [0.18, 0.06], [0.10, 0.085], [0.0, 0.09]], 28), _paints.nut, at)
	var slot := Solid.part(self, Solid.box(Vector3(0.38, 0.03, 0.05)), _paints.slot, at + Vector3(0.0, 0.078, 0.0))
	slot.rotation.y = turned


## A bat handle in its threaded bushing and nut.
func _add_lever(at: Vector3, stands: float) -> void:
	var foot := at + Vector3(0.0, stands, 0.0)
	Solid.part(self, Solid.turned([[0.86, 0.0], [0.86, 0.04], [0.82, 0.06], [0.5, 0.06]], 40), _paints.nut, foot)
	Solid.part(self, Solid.prism(6, 0.80, 0.06, 0.28, 0.035), _paints.nut, foot)
	var thread := [[0.56, 0.2]]
	for i in 5:
		thread.append_array([[0.595, 0.24 + i * 0.075], [0.545, 0.2775 + i * 0.075]])
	thread.append_array([[0.55, 0.62], [0.50, 0.66], [0.30, 0.66], [0.26, 0.60], [0.0, 0.60]])
	Solid.part(self, Solid.turned(thread, 36), _paints.chrome, foot)
	var lever := Node3D.new()
	lever.position = foot + Vector3(0.0, 0.45, 0.0)
	add_child(lever)
	Solid.part(lever, Solid.turned([[0.15, 0.0], [0.15, 0.32], [0.18, 0.62], [0.25, 1.05], [0.30, 1.40], [0.31, 1.58], [0.28, 1.72], [0.20, 1.82], [0.10, 1.865], [0.0, 1.875]], 36), _paints.chrome)
	_levers.append(lever)


func _build_cover() -> void:
	var hinge := _at(SwitchesSpec.Part.COVER)
	Solid.part(self, Solid.slab(Vector2(0.85, 2.05), 0.12, 0.0, 0.08, 0.02), _paints.plate, hinge + Vector3(0.0, 0.0, 1.85))
	_cover.position = hinge + Vector3(0.0, 0.50, 0.0)
	add_child(_cover)
	for x: float in [-0.72, 0.72]:
		Solid.part(self, Solid.box(Vector3(0.07, 0.52, 0.42)), _paints.plate, hinge + Vector3(x, 0.32, 0.0))
	var pin := Solid.part(_cover, Solid.turned([[0.0, -0.80], [0.10, -0.80], [0.10, 0.80], [0.0, 0.80]], 16), _paints.nut)
	pin.rotation.z = -PI / 2.0
	var side := [[3.52, -0.36], [3.60, 0.90], [3.52, 1.42], [3.30, 1.82], [2.92, 2.06], [2.40, 2.16], [1.75, 2.10], [1.10, 1.72], [0.45, 1.05], [0.0, 0.55], [-0.20, 0.28], [-0.24, -0.05]]
	Solid.part(_cover, Solid.drawn_out(side, 0.81, 0.10), _cover_paint)


func _build_rocker() -> void:
	var at := _at(SwitchesSpec.Part.ROCKER)
	Solid.part(self, Solid.framed(Vector2(0.98, 0.65), 0.10, [[0.07, 0.0], [0.07, 0.15], [0.03, 0.20], [-0.02, 0.20], [-0.03, 0.02]]), _paints.dark, at)
	Solid.part(self, Solid.box(Vector3(1.9, 0.01, 1.26)), _paints.slot, at + Vector3(0.0, 0.006, 0.0))
	_rocker.position = at + Vector3(0.0, 0.08, 0.0)
	add_child(_rocker)
	var body := Solid.part(_rocker, Solid.drawn_out([[0.90, -0.10], [0.94, 0.36], [0.92, 0.42], [0.86, 0.44], [0.40, 0.30], [0.0, 0.25], [-0.40, 0.30], [-0.86, 0.44], [-0.92, 0.42], [-0.94, 0.36], [-0.90, -0.10]], 0.61, 0.045), _paints.rocker)
	body.rotation.y = PI * 0.5
	var window := _add_lamp(_rocker, Solid.slab(Vector2(0.05, 0.24), 0.045, 0.0, 0.03, 0.012), Vector3(0.60, 0.352, 0.0))
	window.rotation.z = 0.29


func _build_button() -> void:
	var at := _at(SwitchesSpec.Part.BUTTON)
	Solid.part(self, Solid.turned([[1.10, 0.0], [1.10, 0.11], [1.04, 0.17], [0.88, 0.17], [0.86, 0.02]], 72), _paints.satin, at)
	Solid.part(self, Solid.turned([[0.88, 0.02], [0.0, 0.02]], 40), _paints.slot, at)
	# The two lamps of the button and the rocker come first in `_lamps`.
	_lamps.insert(0, ShaderMaterial.new())
	_lamps[0].shader = preload("res://src/presentation/switches/switches_lamp.gdshader")
	Solid.part(self, Solid.turned([[0.87, 0.03], [0.87, 0.13], [0.84, 0.155], [0.81, 0.13], [0.81, 0.03]], 64), _lamps[0], at)
	_button.position = at
	var disc := Solid.part(_button, Solid.turned([[0.775, -0.5], [0.775, 0.31], [0.75, 0.35], [0.70, 0.365], [0.30, 0.345], [0.0, 0.34]], 72), _paints.satin)
	disc.position = Vector3.ZERO
	add_child(_button)


func _build_key() -> void:
	var at := _at(SwitchesSpec.Part.KEY)
	Solid.part(self, Solid.slab(Vector2(0.78, 0.78), 0.08, 0.0, 0.10, 0.02), _paints.dark, at)
	_key.position = at
	add_child(_key)
	Solid.part(_key, Solid.loft([[Vector2(0.91, 0.91), 0.15, 0.43], [Vector2(0.91, 0.91), 0.15, 0.50], [Vector2(0.72, 0.70), 0.19, 1.12], [Vector2(0.69, 0.67), 0.19, 1.19], [Vector2(0.64, 0.62), 0.20, 1.225], [Vector2(0.45, 0.45), 0.24, 1.205], [Vector2(0.20, 0.20), 0.18, 1.185], [Vector2(0.02, 0.02), 0.02, 1.18]]), _paints.key)


func _build_rotary() -> void:
	var at := _at(SwitchesSpec.Part.ROTARY)
	Solid.part(self, Solid.turned([[2.05, 0.0], [2.05, 0.22], [2.00, 0.36], [1.88, 0.46], [1.72, 0.50], [1.64, 0.49], [1.60, 0.44], [1.52, 0.44], [1.48, 0.52], [1.38, 0.66], [1.22, 0.82], [1.12, 0.90], [1.02, 0.94], [0.0, 0.94]], 88), _paints.rotary, at)
	for i in 4:
		var way := Vector2.from_angle(i * PI * 0.5)
		Solid.part(self, Solid.turned([[0.055, 0.0], [0.05, 0.025], [0.0, 0.035]], 14), _paints.gold, at + Vector3(way.x * 1.80, 0.475, way.y * 1.80))
	_knob.position = at + Vector3(0.0, 0.94, 0.0)
	add_child(_knob)
	Solid.part(_knob, Solid.turned([[0.80, 0.0], [0.80, 0.08], [0.74, 0.14], [0.55, 0.16]], 48), _paints.rotary)
	Solid.part(_knob, Solid.loft([[Vector2(1.0, 0.36), 0.34, 0.10], [Vector2(1.02, 0.34), 0.33, 0.60], [Vector2(1.03, 0.36), 0.35, 0.95], [Vector2(1.01, 0.34), 0.33, 1.08], [Vector2(0.94, 0.27), 0.26, 1.15], [Vector2(0.84, 0.17), 0.16, 1.165]]), _paints.rotary)
	Solid.part(_knob, Solid.turned([[0.10, 1.15], [0.10, 1.175], [0.07, 1.19], [0.0, 1.195]], 20), _paints.gold, Vector3(0.68, 0.0, 0.0))
