class_name GyroballView
extends ModelView
## Shows the gyro ball from above, as it lies in a hand.

const SHOWS := 13.0  # cm
const AWAY := 40.0

var _mirror := StudioMirror.new(0.06, 0.40)
var _model := GyroballModel.new(_mirror.get_texture())


func _init() -> void:
	super(_model, SHOWS, Vector3.ZERO, GyroballToy.LOOKS_DOWN, AWAY)
	add_child(_mirror)
	# Round and glowing: two samples are smooth enough, and much quicker.
	_window.msaa_3d = Viewport.MSAA_2X


func wear(look: Dictionary) -> void:
	_model.wear(look)


func show_toy(toy: RefCounted, seconds: float) -> void:
	super(toy, seconds)
	_model.show_toy(toy as GyroballToy, seconds)
