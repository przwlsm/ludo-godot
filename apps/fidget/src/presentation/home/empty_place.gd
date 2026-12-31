class_name EmptyPlace
extends ToyView
## The hollow of a toy that isn't here yet.

const SHAPES := {"bubbles": 1, "slider": 2}


func _init(toy: String) -> void:
	var shader := preload("res://src/presentation/home/empty_place.gdshader")
	super(shader, shader, 1.0)
	_paint.set_shader_parameter("shape", SHAPES.get(toy, 0))
