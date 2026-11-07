class_name EmeraldBackdrop
extends Control
## The background of the immersive screens, over the lit slate page: a soft
## blue light pool where the hero sits, faint concentric rings around it that
## breathe slowly, and a soft vignette in the lower corners.

## Where the light pool and rings centre, as a fraction of the screen.
var focus := Vector2(0.5, 0.3)
var rings := true
var _time := 0.0


func _init(p_focus := Vector2(0.5, 0.3), p_rings := true) -> void:
	focus = p_focus
	rings = p_rings
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta
	if rings:
		queue_redraw()


func _draw() -> void:
	var c := focus * size
	Textures.draw_at(self, Textures.soft(), c, Vector2(size.x * 0.75, size.x * 0.6), Color(Palette.GLOW_BLUE, 0.22))
	# A soft vignette in the lower corners gives the room depth.
	for corner in [Vector2(0, size.y), Vector2(size.x, size.y)]:
		Textures.draw_at(self, Textures.soft(), corner, size.x * 0.75, Color(0, 0, 0, 0.22))
	if rings:
		for i in 3:
			var r := size.x * (0.22 + 0.14 * i) * (1.0 + 0.012 * sin(_time * 0.8 + i))
			Smooth.ring(self, c, r, 1.5, Color(1, 1, 1, 0.05 - i * 0.012))
