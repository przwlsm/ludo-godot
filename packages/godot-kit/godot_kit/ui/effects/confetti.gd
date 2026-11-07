class_name Confetti
extends CPUParticles2D
## A shower of turning paper bits in the seat colours, for a win.

const COLORS := ["#ef4444", "#10b981", "#f5b014", "#3b82f6", "#c084fc", "#ffd76a", "#ffffff"]

static var _paper: Texture2D


func _init(width: float) -> void:
	if _paper == null:
		var image := Image.create(12, 6, false, Image.FORMAT_RGBA8)
		image.fill(Color.WHITE)
		_paper = ImageTexture.create_from_image(image)
	texture = _paper
	amount = 140
	lifetime = 3.2
	one_shot = true
	explosiveness = 0.75
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = Vector2(width / 2.0, 10)
	direction = Vector2(0, 1)
	spread = 35.0
	initial_velocity_min = 120.0
	initial_velocity_max = 420.0
	gravity = Vector2(0, 340)
	damping_min = 20.0
	damping_max = 60.0
	angular_velocity_min = -540.0
	angular_velocity_max = 540.0
	angle_min = 0.0
	angle_max = 360.0
	scale_amount_min = 1.4
	scale_amount_max = 2.6
	var palette := Gradient.new()
	palette.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in COLORS.size():
		offsets.append(float(i) / COLORS.size())
		colors.append(Color(COLORS[i]))
	palette.offsets = offsets
	palette.colors = colors
	color_initial_ramp = palette
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.8, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	color_ramp = fade
	finished.connect(queue_free)


func _ready() -> void:
	emitting = true
