class_name ThroneArt
extends Control
## A hall's throne, drawn in its colours: a tall carved back with a gem, arms,
## a cushioned seat and a plinth. Lit once won; a dim silhouette until then.

var hall_id: String
var won := true


func _init(p_hall_id: String, p_won := true, side := 120.0) -> void:
	hall_id = p_hall_id
	won = p_won
	custom_minimum_size = Vector2(side, side)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var hall: Dictionary = Cups.hall(hall_id)
	var s := minf(size.x, size.y)
	var o := (size - Vector2(s, s)) / 2.0
	var p := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * s
	var base := Color(hall.throne.base)
	var light := Color(hall.throne.light)
	var gem: String = hall.throne.gem
	if not won:
		base = Color(0.1, 0.13, 0.3, 0.35)
		light = Color(0.1, 0.13, 0.3, 0.25)
	Textures.draw_at(self, Textures.soft(), p.call(0.5, 0.92), Vector2(s * 0.42, s * 0.08), Color(0, 0, 0, 0.3 if won else 0.1))
	# The back: a tall arch with a crest.
	Smooth.polygon(self, PackedVector2Array([p.call(0.3, 0.62), p.call(0.3, 0.2), p.call(0.4, 0.1), p.call(0.5, 0.04), p.call(0.6, 0.1), p.call(0.7, 0.2), p.call(0.7, 0.62)]), base)
	Smooth.polygon(self, PackedVector2Array([p.call(0.36, 0.6), p.call(0.36, 0.23), p.call(0.5, 0.12), p.call(0.64, 0.23), p.call(0.64, 0.6)]), light if won else base)
	# Seat, arms and plinth.
	Smooth.rounded_rect(self, Rect2(p.call(0.24, 0.56), Vector2(0.52, 0.12) * s), s * 0.04, base)
	Smooth.rounded_rect(self, Rect2(p.call(0.18, 0.46), Vector2(0.1, 0.24) * s), s * 0.04, base)
	Smooth.rounded_rect(self, Rect2(p.call(0.72, 0.46), Vector2(0.1, 0.24) * s), s * 0.04, base)
	Smooth.rounded_rect(self, Rect2(p.call(0.28, 0.68), Vector2(0.44, 0.16) * s), s * 0.03, base.darkened(0.2) if won else base)
	Smooth.rounded_rect(self, Rect2(p.call(0.2, 0.82), Vector2(0.6, 0.08) * s), s * 0.03, base.darkened(0.3) if won else base)
	if won:
		Smooth.rounded_rect(self, Rect2(p.call(0.3, 0.57), Vector2(0.4, 0.05) * s), s * 0.02, light)
		Textures.draw_at(self, Textures.soft(), p.call(0.42, 0.24), s * 0.08, Color(1, 1, 1, 0.45))
		if gem != "":
			Smooth.circle(self, p.call(0.5, 0.26), s * 0.055, Color(gem))
			Smooth.circle(self, p.call(0.485, 0.245), s * 0.018, Color(1, 1, 1, 0.8))
