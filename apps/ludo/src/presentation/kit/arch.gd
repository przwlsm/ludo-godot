class_name Arch
## The throne arch the Royal Road uses as its emblem: a tall rounded-top shape
## edged in gold with a glowing "R" (won), or dim with a "?" (locked). Drawn
## at any size onto any control.


## Draws an arch filling `rect`. `state` is "won", "open" or "locked";
## `light` is for an arch on a white card instead of on emerald; `tint` fills
## it in a hall's own colour (dimmed until won).
static func paint(ci: CanvasItem, rect: Rect2, state := "won", letter := "R", light := false, tint := Color.TRANSPARENT) -> void:
	var w := rect.size.x
	var r := w / 2.0
	var lit := state == "won" or (light and state == "open")
	var edge := Palette.GOLD if lit else (Color(Palette.GOLD, 0.55) if state == "open" else (Color(0, 0, 0, 0.12) if light else Color(1, 1, 1, 0.16)))
	var fill := Color("#2c5640") if lit else (Color("#efeadf") if light else Color(1, 1, 1, 0.04))
	if tint.a > 0.0:
		fill = tint if lit else Color(tint, 0.4)
		if not lit:
			edge = Color(tint.lightened(0.45), 0.55)
	_shape(ci, rect, r, edge)
	_shape(ci, rect.grow(-maxf(2.5, w * 0.045)), r - maxf(2.5, w * 0.045), fill)
	if lit:
		Textures.draw_at(ci, Textures.soft(), rect.get_center() - Vector2(0, rect.size.y * 0.08), Vector2(w * 0.5, w * 0.5), Color(1, 0.85, 0.4, 0.25))
	var ink := Palette.GOLD if lit else (Color(Palette.GOLD, 0.7) if state == "open" else (Color(0, 0, 0, 0.25) if light else Color(1, 1, 1, 0.3)))
	if tint.a > 0.0 and not lit:
		ink = Color(1, 1, 1, 0.55)
	ScreenKit.centered_text(ci, letter if state != "locked" or tint.a > 0.0 else "?", rect.get_center() + Vector2(0, rect.size.y * 0.04), int(w * 0.42), ink, UiTheme.display_font())


## A rectangle whose top is a half circle.
static func _shape(ci: CanvasItem, rect: Rect2, r: float, color: Color) -> void:
	var points := PackedVector2Array()
	var c := Vector2(rect.get_center().x, rect.position.y + r)
	for i in 25:
		var a := PI + PI * i / 24.0
		points.append(c + Vector2(cos(a), sin(a)) * r)
	var bottom := rect.end.y
	var corner := minf(r * 0.35, 14.0)
	points.append(Vector2(rect.end.x, bottom - corner))
	points.append(Vector2(rect.end.x - corner * 0.3, bottom - corner * 0.3))
	points.append(Vector2(rect.end.x - corner, bottom))
	points.append(Vector2(rect.position.x + corner, bottom))
	points.append(Vector2(rect.position.x + corner * 0.3, bottom - corner * 0.3))
	points.append(Vector2(rect.position.x, bottom - corner))
	Smooth.polygon(ci, points, color)


## An arch as a control `side` wide (and 1.35 times as tall).
static func control(state: String, width: float, letter := "R", light := false) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(width, width * 1.35)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	node.draw.connect(func() -> void:
		var w := minf(node.size.x, node.size.y / 1.35)
		paint(node, Rect2(Vector2((node.size.x - w) / 2.0, (node.size.y - w * 1.35) / 2.0), Vector2(w, w * 1.35)), state, letter, light)
	)
	return node
