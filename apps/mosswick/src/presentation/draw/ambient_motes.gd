class_name AmbientMotes
extends CPUParticles2D
## Slow glowing motes drifting up the page, like pollen in late sun. Very few
## and very faint, so the page feels alive without distracting. Off when the
## player asks for reduced motion.

static var _dot: Texture2D


func _init(area: Vector2, color := Color("#FFD27A")) -> void:
	if _dot == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 32
		texture.height = 32
		_dot = texture
	texture = _dot
	amount = 18
	lifetime = 9.0
	preprocess = 9.0
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	cover(area)
	direction = Vector2(0, -1)
	spread = 25.0
	gravity = Vector2.ZERO
	initial_velocity_min = 8.0
	initial_velocity_max = 22.0
	scale_amount_min = 0.25
	scale_amount_max = 0.7
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	fade.colors = PackedColorArray([Color(color, 0.0), Color(color, 0.55), Color(color, 0.4), Color(color, 0.0)])
	color_ramp = fade


## Spreads the motes over an area of this size (the window changed).
func cover(area: Vector2) -> void:
	emission_rect_extents = area / 2.0
	position = area / 2.0


func _ready() -> void:
	emitting = not UiFeedback.reduced_motion()
