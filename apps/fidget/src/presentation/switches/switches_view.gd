class_name SwitchesView
extends ModelView
## Shows the panel, looking down at it a little from the player's side.

const SHOWS := 13.6  # cm
const AWAY := 62.0
const WIDE := 0.56

var _mirror := StudioMirror.new(0.07, 0.38)
var _model := SwitchesModel.new(_mirror.get_texture())


func _init() -> void:
	super(_model, SHOWS, Vector3(0.0, 0.0, -SwitchesToy.LOOKS_AT.y * 100.0 / sin(SwitchesToy.LOOKS_DOWN)), SwitchesToy.LOOKS_DOWN, AWAY, WIDE)
	add_child(_mirror)
	# The panel fills the whole screen, and few of its edges are slanted.
	_window.msaa_3d = Viewport.MSAA_2X


func wear(look: Dictionary) -> void:
	_model.wear(look)


func show_toy(toy: RefCounted, seconds: float) -> void:
	super(toy, seconds)
	_model.show_toy(toy as SwitchesToy, seconds)
