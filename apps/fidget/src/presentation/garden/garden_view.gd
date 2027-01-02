class_name GardenView
extends ModelView
## Shows the garden from a little above, as one looks at a bowl on a table.

const SHOWS := 13.6  # cm

var _model := GardenModel.new()


func _init() -> void:
	super(_model, SHOWS, GardenToy.MIDDLE, GardenToy.LOOKS_DOWN, GardenToy.AWAY)


func wear(look: Dictionary) -> void:
	_model.wear(look)


func show_toy(toy: RefCounted, seconds: float) -> void:
	super(toy, seconds)
	_model.show_toy(toy as GardenToy)
