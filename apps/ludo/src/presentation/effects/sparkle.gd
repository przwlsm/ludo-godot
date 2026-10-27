class_name Sparkle
## A one-shot burst of soft glowing sparks that fly out, fall and fade. Frees
## itself when done.


static func burst(parent: Node, at: Vector2, color: Color, amount := 24, reach := 40.0) -> void:
	var sparks := CPUParticles2D.new()
	sparks.position = at
	sparks.one_shot = true
	sparks.explosiveness = 0.92
	sparks.amount = amount
	sparks.lifetime = 0.75
	sparks.texture = Textures.soft()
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
