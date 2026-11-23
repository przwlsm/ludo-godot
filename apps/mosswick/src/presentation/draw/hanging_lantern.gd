class_name HangingLantern
extends Control
## A little lantern on a string with a warm glow, swaying gently (it hangs
## above the title in the Figma splash screen).

var _time := 0.0


func _init(height := 120.0) -> void:
	custom_minimum_size = Vector2(height * 0.7, height)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(not UiFeedback.reduced_motion())


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var top := Vector2(size.x / 2.0, 0.0)
	var length := size.y * 0.42
	var swing := sin(_time * 1.3) * 0.08
	var hook := top + Vector2(0, length).rotated(swing)
	Smooth.line(self, PackedVector2Array([top, hook]), Palette.WOOD_LIGHT, 3.0)
	var r := size.y * 0.2
	var center := hook + Vector2(0, r * 1.05).rotated(swing)
	var pulse := 0.85 + sin(_time * 2.1) * 0.15
	for i in 4:
		Smooth.circle(self, center, r * (2.3 - i * 0.35), Color(Palette.GLOW, 0.08 * pulse))
	Smooth.circle(self, center, r, Palette.HONEY)
	Smooth.circle(self, center + Vector2(0, -r * 0.1), r * 0.62, Palette.GLOW.lightened(0.4))
	Smooth.rounded_rect(self, Rect2(center + Vector2(-r * 0.45, -r * 1.12), Vector2(r * 0.9, r * 0.28)), r * 0.1, Palette.WOOD)
	Smooth.rounded_rect(self, Rect2(center + Vector2(-r * 0.35, r * 0.88), Vector2(r * 0.7, r * 0.22)), r * 0.08, Palette.WOOD)
