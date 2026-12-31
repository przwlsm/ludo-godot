class_name MusicboxView
extends ModelView
## Shows the movement on its wooden board.

const SHOWS := 8.6  # cm
const AWAY := 34.0

var _mirror := StudioMirror.new(0.07, 0.42)
var _model := MusicboxModel.new(_mirror.get_texture())


func _init() -> void:
	super(_model, SHOWS, Vector3.ZERO, MusicboxToy.LOOKS_DOWN, AWAY)
	add_child(_mirror)


func wear(look: Dictionary) -> void:
	_model.wear(look)


func show_toy(toy: RefCounted, seconds: float) -> void:
	super(toy, seconds)
	_model.show_toy(toy as MusicboxToy)
