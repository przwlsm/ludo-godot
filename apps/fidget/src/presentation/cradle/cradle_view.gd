class_name CradleView
extends ToyView

const DECIMETRE := 0.1
## Air between the hanging balls and the base (m).
const GAP := 0.006


func _init() -> void:
	super(preload("res://src/presentation/cradle/cradle.gdshader"), preload("res://src/presentation/cradle/cradle_card.gdshader"), DECIMETRE)


func wear(data: Dictionary) -> void:
	var look := CradleLook.from_dict(data)
	for part: String in ["ball", "frame", "base", "glow"]:
		_colour(part, look.get(part))
	_paint.set_shader_parameter("metal", look.metal)
	_paint.set_shader_parameter("rough", look.rough)


func show_toy(toy: RefCounted, seconds: float) -> void:
	var cradle := toy as CradleToy
	var spec := cradle.spec
	var balls := PackedVector2Array()
	var smears := PackedVector2Array()
	for i in CradleSpec.BALLS:
		var angle := cradle.state.angle[i]
		var smear := Vector2(cos(angle), sin(angle)) * cradle.state.speed[i] * spec.string * shown_for(seconds) / unit
		balls.append(spec.ball_at(i, angle) / unit - smear * 0.5)
		smears.append(smear)
	_paint.set_shader_parameter("balls", balls)
	_paint.set_shader_parameter("smears", smears)
	_paint.set_shader_parameter("ball_size", spec.radius / unit)
	_paint.set_shader_parameter("hooks", spec.top / unit)
	_paint.set_shader_parameter("base_y", (spec.top - spec.string - spec.radius - GAP) / unit)
	_paint.set_shader_parameter("tilt", cradle.lean)
	_paint.set_shader_parameter("dark", cradle.dark)
