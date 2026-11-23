class_name Sparkle
## A one-shot burst of soft glowing sparks that fly out, fall and fade. Frees
## itself when done.

static var _glow: Texture2D


static func burst(parent: Node, at: Vector2, color: Color, amount := 24, reach := 40.0) -> void:
	var sparks := CPUParticles2D.new()
	sparks.position = at
	sparks.one_shot = true
	sparks.explosiveness = 0.92
	sparks.amount = amount
	sparks.lifetime = 0.75
	sparks.texture = _soft()
	sparks.direction = Vector2.UP
	sparks.spread = 180.0
	sparks.initial_velocity_min = reach * 2.5
	sparks.initial_velocity_max = reach * 6.0
	sparks.gravity = Vector2(0, reach * 12.0)
	sparks.damping_min = reach * 1.5
	sparks.damping_max = reach * 3.0
	sparks.scale_amount_min = reach / 256.0 * 0.35
	sparks.scale_amount_max = reach / 256.0 * 0.8
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.6, 1.0])
	fade.colors = PackedColorArray([Color(color.lightened(0.35), 1.0), Color(color, 0.85), Color(color, 0.0)])
	sparks.color_ramp = fade
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1))
	shrink.add_point(Vector2(1, 0.2))
	sparks.scale_amount_curve = shrink
	parent.add_child(sparks)
	sparks.emitting = true
	sparks.finished.connect(sparks.queue_free)


## A white dot that fades to clear at the edge; the ramp above tints it.
static func _soft() -> Texture2D:
	if _glow == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		var texture := GradientTexture2D.new()
		texture.gradient = gradient
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(1.0, 0.5)
		texture.width = 64
		texture.height = 64
		_glow = texture
	return _glow
