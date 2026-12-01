class_name RoadPath
extends LevelPath
## The road-style level trail (Figma "Lantern Garden"): a dark winding road
## with a dashed middle line over the district's painting. Solved levels are
## cream coins with gold stars under them; the next level is a big gold ring
## with a red gem; locked levels are smoky discs; the chapter's last level is
## a boss chest on a red ribbon; the companion waits by the next level on a
## green card under a HERE! tag.

const ROAD_STEP := 150.0
const ROAD_NODE := 104.0
const ROAD_LANES := [0.2, 0.46, 0.62, 0.74, 0.6, 0.3, 0.36, 0.6, 0.74, 0.5]
const ROAD := Color("#363542")
const ROAD_EDGE := Color("#5C5A6A")
const RIM := Color("#F4CDB9")
const RIM_LIP := Color("#C98F76")
const FACE := Color("#FFF6F0")
const INK := Color("#4A2E22")
const GEM := Color("#D6363A")
const RIBBON := Color("#C8302F")
const RIBBON_DARK := Color("#8E1E22")
const CARD := Color("#5FA05A")
const CARD_LIP := Color("#3F7440")
const SMOKE := Color(0.08, 0.08, 0.12, 0.62)
const STAR := Color("#F2B33D")


func _step() -> float:
	return ROAD_STEP


func _lane(i: int) -> float:
	return ROAD_LANES[i % ROAD_LANES.size()]


func _radius(i: int) -> float:
	if _states[i] == CURRENT:
		return BIG / 2.0
	if _is_summit(i):
		return SUMMIT / 2.0
	return ROAD_NODE / 2.0


## The road: a smooth curve through every node, entering from below and
## leaving past the top, with a soft edge and a dashed middle line.
func _draw_ground() -> void:
	var count := _numbers.size()
	if count == 0:
		return
	var points := PackedVector2Array()
	var first := node_center(0)
	var last := node_center(count - 1)
	points.append(Vector2(first.x - size.x * 0.3, first.y + _step() * 1.2))
	for i in count:
		points.append(node_center(i))
	points.append(Vector2(last.x + size.x * 0.18, last.y - _step() * 0.9))
	var curve := _smooth(points)
	Smooth.line(self, curve, Color(ROAD_EDGE, 0.85), 70.0)
	Smooth.line(self, curve, ROAD, 58.0)
	var walked := 0.0
	for k in curve.size() - 1:
		var a := curve[k]
		var b := curve[k + 1]
		var length := a.distance_to(b)
		var d := 0.0
		while d < length:
			var phase := fmod(walked + d, 34.0)
			if phase < 18.0:
				var run := minf(18.0 - phase, length - d)
				Smooth.line(self, PackedVector2Array([a.move_toward(b, d), a.move_toward(b, d + run)]), Color(1, 1, 1, 0.75), 5.0)
				d += run
			else:
				d += 34.0 - phase
		walked += length


## A Catmull-Rom curve through `points`, a few steps per stretch.
func _smooth(points: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in points.size() - 1:
		var p0 := points[maxi(0, i - 1)]
		var p1 := points[i]
		var p2 := points[i + 1]
		var p3 := points[mini(points.size() - 1, i + 2)]
		for k in 14:
			var t := k / 14.0
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(points[points.size() - 1])
	return out


func _draw_node(i: int) -> void:
	var state: int = _states[i]
	var c := node_center(i)
	var sink := 5.0 if _press == i else 0.0
	if state == CURRENT:
		_draw_road_current(c, _numbers[i], sink)
	elif _is_summit(i):
		_draw_chest(c, i, sink)
	elif state == LOCKED:
		var r := ROAD_NODE / 2.0 * 0.78
		Smooth.circle(self, c, r + 6.0, Color(0, 0, 0, 0.2))
		Smooth.circle(self, c, r, SMOKE)
		Smooth.ring(self, c, r - 1.0, 2.0, Color(1, 1, 1, 0.16))
		Glyph.draw(self, "lock", Rect2(c - Vector2(17, 19), Vector2(34, 34)), Color(1, 1, 1, 0.7))
		_label(c + Vector2(0, r + 36), str(_numbers[i]), Fonts.SMALL, Color(1, 1, 1, 0.85))
	else:
		var r := ROAD_NODE / 2.0
		var top := c + Vector2(0, sink)
		Smooth.circle(self, c + Vector2(0, 9), r, RIM_LIP)
		Smooth.circle(self, top, r, RIM)
		Smooth.circle(self, top, r - 7.0, FACE)
		Smooth.ellipse(self, top + Vector2(0, -r * 0.5), Vector2(r * 0.5, r * 0.16), Color(1, 1, 1, 0.7))
		_number(top, _numbers[i], 36, INK)
		_gold_stars(c + Vector2(0, r + 26.0), _stars[i])
		if state == PERFECT:
			var leaf := c + Vector2(r * 0.74, -r * 0.6)
			Smooth.circle(self, leaf, 17, Palette.LEAF)
			Glyph.draw(self, "leaf", Rect2(leaf - Vector2(12, 12), Vector2(24, 24)), Color.WHITE)


## Three gold stars under a solved level; the middle one sits a little higher.
func _gold_stars(center: Vector2, earned: int) -> void:
	for k in 3:
		var at := center + Vector2((k - 1) * 32.0, -5.0 if k == 1 else 0.0)
		var lit := k < earned
		Smooth.polygon(self, Smooth.star(at + Vector2(0, 2), 15.0), Color(0, 0, 0, 0.25))
		Smooth.polygon(self, Smooth.star(at, 15.0), STAR if lit else Color(1, 1, 1, 0.3))


## The next level: a glowing gold ring on a dark notch, a cream face with
## its number, and a red gem hanging under it. It bobs gently.
func _draw_road_current(c: Vector2, number: int, sink: float) -> void:
	var r := BIG / 2.0 * 0.86
	c.y += sin(_time * 2.2) * 4.0
	var pulse := 0.5 + 0.5 * sin(_time * 2.8)
	Smooth.circle(self, c, r + 30.0, Color(StarRow.GOLD, 0.1 + 0.06 * pulse))
	Smooth.circle(self, c, r + 14.0, Color(StarRow.GOLD, 0.22))
	Smooth.rounded_rect(self, Rect2(c + Vector2(-26, -r - 14), Vector2(52, 26)), 8.0, Color("#6B3A12"))
	Smooth.circle(self, c + Vector2(0, 10), r, Palette.HONEY_DARK)
	var top := c + Vector2(0, sink)
	Smooth.circle(self, top, r, StarRow.GOLD)
	Smooth.circle(self, top, r * 0.8, Color("#FFF1E6"))
	Smooth.ellipse(self, top + Vector2(0, -r * 0.45), Vector2(r * 0.45, r * 0.15), Color(1, 1, 1, 0.8))
	_number(top, number, 44, INK)
	var gem := top + Vector2(0, r + 4.0)
	Smooth.polygon(self, PackedVector2Array([gem + Vector2(0, -16), gem + Vector2(15, 0), gem + Vector2(0, 16), gem + Vector2(-15, 0)]), GEM)
	Smooth.polygon(self, PackedVector2Array([gem + Vector2(0, -16), gem + Vector2(7, -4), gem + Vector2(-7, -4)]), Color(1, 1, 1, 0.45))


## The chapter's last level: a cream chest plate in a gold frame, locked
## until reached, on a red ribbon with its name and number.
func _draw_chest(c: Vector2, i: int, sink: float) -> void:
	var w := 140.0
	var h := 118.0
	var plate := Rect2(c + Vector2(-w / 2.0, -h / 2.0 - 20.0 + sink), Vector2(w, h))
	Smooth.rounded_rect(self, Rect2(plate.position + Vector2(0, 8), plate.size), 30.0, Palette.HONEY_DARK)
	Smooth.rounded_rect(self, plate, 30.0, StarRow.GOLD)
	Smooth.rounded_rect(self, plate.grow(-9.0), 23.0, Color("#FFF1E6"))
	var icon := "lock" if _states[i] == LOCKED else "chest"
	Glyph.draw(self, icon, Rect2(plate.get_center() - Vector2(30, 40), Vector2(60, 60)), Color("#A0602E"))
	var text := "%s · %d" % [summit_name.to_upper(), _numbers[i]]
	var font := Fonts.caps(800, 1)
	var fs := Fonts.TINY - 2
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var ribbon := Rect2(Vector2(c.x - maxf(w * 0.62, tw / 2.0 + 30.0), plate.end.y - 34.0), Vector2(maxf(w * 1.24, tw + 60.0), 58.0))
	Smooth.rounded_rect(self, Rect2(ribbon.position + Vector2(0, 7), ribbon.size), 28.0, RIBBON_DARK)
	Smooth.rounded_rect(self, ribbon, 28.0, RIBBON)
	Smooth.rounded_rect(self, Rect2(ribbon.position + Vector2(22, 6), Vector2(ribbon.size.x - 44, 10)), 5.0, Color(1, 1, 1, 0.16))
	draw_string(font, Vector2(c.x - tw / 2.0, ribbon.get_center().y + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)


## The companion on a green card beside the next level, under a HERE! tag.
func _draw_companion(current: Vector2) -> void:
	var side := 1.0 if current.x <= size.x * 0.55 else -1.0
	var c := Vector2(clampf(current.x + side * 170.0, 70.0, size.x - 70.0), current.y + 10.0)
	var card := Rect2(c - Vector2(58, 58), Vector2(116, 116))
	Smooth.rounded_rect(self, Rect2(card.position + Vector2(0, 8), card.size), 28.0, CARD_LIP)
	Smooth.rounded_rect(self, card, 28.0, CARD)
	Smooth.circle(self, c, 46.0, Color(1, 1, 1, 0.85))
	var inner := Rect2(c - Vector2(38, 38), Vector2(76, 76))
	for layer in companion:
		if layer != null:
			draw_texture_rect(layer, inner, false)
	var coin := card.position + Vector2(4, card.size.y - 4)
	Smooth.circle(self, coin, 21.0, Palette.HONEY_DARK)
	Smooth.circle(self, coin, 17.0, StarRow.GOLD)
	Glyph.draw(self, "acorn", Rect2(coin - Vector2(12, 12), Vector2(24, 24)), Palette.WOOD)
	var font := Fonts.caps(800, 2)
	var fs := Fonts.TINY - 1
	var text := "HERE!"
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var bob := sin(_time * 2.6) * 3.0
	var tag := Rect2(Vector2(c.x - tw / 2.0 - 18.0, card.position.y - 52.0 + bob), Vector2(tw + 36.0, 40.0))
	var tip := Vector2(tag.get_center().x, tag.end.y + 10.0)
	Smooth.polygon(self, PackedVector2Array([tip + Vector2(-9, -11), tip + Vector2(9, -11), tip]), RIBBON)
	Smooth.rounded_rect(self, tag, 16.0, RIBBON)
	draw_string(font, Vector2(tag.position.x + 18.0, tag.get_center().y + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)
