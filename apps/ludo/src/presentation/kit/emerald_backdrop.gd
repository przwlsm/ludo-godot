class_name EmeraldBackdrop
extends Control
## The background of the immersive screens: deep emerald darkening to the
## bottom, a soft light pool where the hero sits, and faint concentric rings
## around it that breathe slowly.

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
	var bands := 32
	for i in bands:
		var t := float(i) / bands
		draw_rect(Rect2(0, size.y * t, size.x, size.y / bands + 1.0), Palette.EMERALD_TOP.lerp(Palette.EMERALD_BOTTOM, t))
	var c := focus * size
	Textures.draw_at(self, Textures.soft(), c, Vector2(size.x * 0.75, size.x * 0.6), Color(0.45, 0.75, 0.55, 0.18))
	if rings:
		for i in 3:
			var r := size.x * (0.22 + 0.14 * i) * (1.0 + 0.012 * sin(_time * 0.8 + i))
			Smooth.ring(self, c, r, 1.5, Color(1, 1, 1, 0.05 - i * 0.012))
