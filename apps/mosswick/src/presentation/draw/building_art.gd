class_name BuildingArt
extends Control
## A village building as a little living scene, drawn in code: its own shape
## (KINDS), a sky, hills and flowers. `life` takes it from abandoned (grey,
## dark windows, nothing moves) to restored (warm light, smoke, turning
## sails). Moss clumps cover it; brush_at() sweeps them off as falling leaves.
## Everything is drawn on a 400 x 300 canvas that fills the control.

## Moss was swept off here (control coordinates).
signal brushed(at: Vector2)

const KINDS := ["cottage", "well", "bakery", "mill", "telescope", "workshop"]
const CANVAS := Vector2(400, 300)
const CLUMPS := 44
const GROUND := 246.0
const MOSS := [Color("#3F6B35"), Color("#54853F"), Color("#6C9C4A")]
## Roof (or main) colours for each building's three styles.
const ACCENTS := {
	"cottage": [Color("#8FA64E"), Color("#D2693F"), Color("#94684A")],
	"well": [Color("#8A9A6B"), Color("#C4593F"), Color("#E38BA6")],
	"bakery": [Color("#D9883F"), Color("#D2593F"), Color("#94684A")],
	"mill": [Color("#9A6A42"), Color("#4C8FC4"), Color("#5E9A52")],
	"telescope": [Color("#D9A441"), Color("#4FA392"), Color("#5B57A6")],
	"workshop": [Color("#C0503F"), Color("#3F8FA6"), Color("#8A56A8")],
}
## Buildings shown at dusk, when their lights and stars look best.
const DUSK := ["telescope", "workshop"]

var kind: String
var accent: Color:
	set(value):
		accent = value
		queue_redraw()
## 0 abandoned .. 1 restored.
var life := 0.0:
	set(value):
		life = clampf(value, 0.0, 1.0)
		queue_redraw()
## Vertical squash of the building, for a happy bounce (1 is at rest).
var stretch := 1.0
## Animates while true (smoke, sails, lights). Off for small still cards.
var alive := false
## Rounded corners with a thin gold edge, for a picture on night glass.
var framed := true

var _time := 0.0
var _clumps: Array[Vector3] = []  # x, y, radius
var _cover := PackedFloat32Array()  # each clump's size now, 0..1
var _goal := PackedFloat32Array()  # and where it is shrinking to
var _leaves: Array[Dictionary] = []


## `moss`: how much covers it, 0..1.
func _init(p_kind: String, style := 0, p_life := 0.0, moss := 0.0, p_alive := false) -> void:
	kind = p_kind if KINDS.has(p_kind) else KINDS[0]
	accent = accent_of(kind, style)
	life = p_life
	alive = p_alive
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_grow_moss()
	set_moss(moss)


static func accent_of(p_kind: String, style: int) -> Color:
	var list: Array = ACCENTS.get(p_kind, ACCENTS["cottage"])
	return list[posmod(style, list.size())]


func _ready() -> void:
	resized.connect(queue_redraw)
	_update_processing()


## Covers this share of the building at once.
func set_moss(share: float) -> void:
	for i in CLUMPS:
		_cover[i] = 1.0 if i < roundi(share * CLUMPS) else 0.0
		_goal[i] = _cover[i]
	queue_redraw()


## The share of moss still on it.
func moss() -> float:
	var left := 0
	for value in _goal:
		if value > 0.0:
			left += 1
	return float(left) / CLUMPS


## Lets moss fall until only `share` is left, one clump after another.
func shed_to(share: float) -> void:
	var keep := roundi(share * CLUMPS)
	for i in range(CLUMPS - 1, -1, -1):
		if i < keep or _goal[i] <= 0.0:
			continue
		_drop(i)
		if not UiFeedback.reduced_motion() and is_inside_tree():
			await get_tree().create_timer(0.07).timeout


## Sweeps off the moss within `radius` of a point (both in this control's
## coordinates). Returns how many clumps came off.
func brush_at(point: Vector2, radius: float) -> int:
	var at := (point - _origin()) / _scale()
	var reach := radius / _scale()
	var count := 0
	for i in CLUMPS:
		if _goal[i] > 0.0 and Vector2(_clumps[i].x, _clumps[i].y).distance_to(at) < reach + _clumps[i].z * 0.5:
			_drop(i)
			count += 1
	if count > 0:
		brushed.emit(point)
	return count


func _drop(i: int) -> void:
	_goal[i] = 0.0
	if UiFeedback.reduced_motion():
		_cover[i] = 0.0
		queue_redraw()
		return
	for n in 3:
		var turn := i * 2.4 + n * 2.1
		_leaves.append({"at": Vector2(_clumps[i].x, _clumps[i].y), "go": Vector2(cos(turn) * 70.0, -60.0 - 25.0 * n), "turn": turn, "age": 0.0, "shade": (i + n) % 3})
	_update_processing()


func _update_processing() -> void:
	set_process((alive and not UiFeedback.reduced_motion()) or not _leaves.is_empty())


func _process(delta: float) -> void:
	_time += delta
	for i in CLUMPS:
		_cover[i] = move_toward(_cover[i], _goal[i], delta * 5.0)
	for leaf in _leaves:
		leaf.age += delta
		leaf.go += Vector2(0, 260.0) * delta
		leaf.at += (leaf.go + Vector2(sin(leaf.age * 7.0 + leaf.turn) * 40.0, 0)) * delta
	_leaves = _leaves.filter(func(leaf: Dictionary) -> bool: return leaf.age < 1.1)
	if _leaves.is_empty():
		_update_processing()
	queue_redraw()


## Same moss every time: spread over the building by a fixed sequence.
func _grow_moss() -> void:
	_cover.resize(CLUMPS)
	_goal.resize(CLUMPS)
	# Half its width, the top of its middle, and how far the top drops at the sides.
	var shape: Vector3 = {"mill": Vector3(62, 72, 34), "telescope": Vector3(72, 92, 44), "well": Vector3(76, 84, 46)}.get(kind, Vector3(114, 82, 74))
	for i in CLUMPS:
		var x := fposmod(0.5 + i * 0.754877, 1.0)
		var y := fposmod(0.5 + i * 0.569840, 1.0)
		var side := (x - 0.5) * 2.0
		# Thickest on the roof and along the ground, thinner over the windows.
		var down := y * y * 1.6 if y < 0.5 else 1.0 - (1.0 - y) * (1.0 - y) * 2.4
		_clumps.append(Vector3(200.0 + side * shape.x, lerpf(shape.y + shape.z * absf(side), GROUND - 2.0, down), 9.5 + 6.0 * fposmod(i * 0.37, 1.0)))


# ---------- drawing ----------

func _scale() -> float:
	return maxf(size.x / CANVAS.x, size.y / CANVAS.y)


## The canvas covers the control; its ground stays in view.
func _origin() -> Vector2:
	var spare := size - CANVAS * _scale()
	return Vector2(spare.x / 2.0, spare.y * 0.72)


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var s := _scale()
	draw_set_transform(_origin(), 0.0, Vector2(s, s))
	_scenery()
	var lift := GROUND * (1.0 - stretch)
	draw_set_transform(_origin() + Vector2(0, lift) * s, 0.0, Vector2(s, s * stretch))
	Smooth.ellipse(self, Vector2(200, GROUND + 3), Vector2(132, 11), Color(0.05, 0.1, 0.08, 0.28))
	match kind:
		"well": _well()
		"bakery": _bakery()
		"mill": _mill()
		"telescope": _telescope()
		"workshop": _workshop()
		_: _cottage()
	for i in CLUMPS:
		if _cover[i] > 0.02:
			_clump(i)
	draw_set_transform(_origin(), 0.0, Vector2(s, s))
	_flowers()
	for leaf in _leaves:
		var fade := clampf((1.1 - leaf.age) * 2.5, 0.0, 1.0)
		Smooth.polygon(self, Glyph.leaf_points(leaf.at, 15.0, leaf.turn + leaf.age * 5.0), Color(MOSS[leaf.shade].lightened(0.2), fade))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if framed:
		PictureFrame.draw(self, size, 22.0, Palette.GLASS.lightened(0.05), Color(Palette.GOLD_TRIM, 0.35))


## A colour as it looks now: greyed and darker while abandoned.
func _c(colour: Color) -> Color:
	return Color(colour.lerp(Color("#5F6F68"), 0.62 * (1.0 - life)).darkened(0.16 * (1.0 - life)), colour.a)


func _fade(top: Color, bottom: Color, from: float, to: float) -> void:
	draw_polygon(PackedVector2Array([Vector2(-40, from), Vector2(440, from), Vector2(440, to), Vector2(-40, to)]), PackedColorArray([top, top, bottom, bottom]))


func _scenery() -> void:
	var dusk := DUSK.has(kind)
	var top := Color("#3B3A78") if dusk else Color("#63BEDB")
	var low := Color("#F4A57F") if dusk else Color("#FFE9BC")
	_fade(Color("#33484C").lerp(top, life), Color("#71827A").lerp(low, life), -120.0, 200.0)
	if dusk:
		for i in 16:
			var at := Vector2(fposmod(i * 97.0, 400.0), fposmod(i * 41.0, 118.0) - 14.0)
			Smooth.circle(self, at, 1.3 + (i % 3) * 0.5, Color(1, 0.97, 0.85, life * (0.55 + 0.4 * sin(_time * 1.6 + i * 1.9))))
	else:
		for ring in 3:
			Smooth.circle(self, Vector2(326, 62), 24.0 + ring * 15.0, Color(1.0, 0.93, 0.68, life * [0.95, 0.24, 0.12][ring]))
		_cloud(Vector2(fposmod(70.0 + _time * 5.0, 520.0) - 60.0, 52), 1.0)
		_cloud(Vector2(fposmod(290.0 + _time * 3.0, 520.0) - 60.0, 96), 0.65)
	Smooth.ellipse(self, Vector2(70, 262), Vector2(190, 88), _c(Color("#7FB88A") if not dusk else Color("#4E6E7A")))
	Smooth.ellipse(self, Vector2(345, 268), Vector2(180, 78), _c(Color("#6CAB72") if not dusk else Color("#43626B")))
	for x: float in [22.0, 54.0, 352.0, 384.0]:
		_tree(Vector2(x, 222.0 + fposmod(x, 13.0)), 0.8 + fposmod(x * 0.13, 0.4))
	Smooth.ellipse(self, Vector2(200, 316), Vector2(330, 82), _c(Color("#7DB04F") if not dusk else Color("#4F7F55")))
	Smooth.polygon(self, PackedVector2Array([Vector2(184, 247), Vector2(216, 247), Vector2(256, 330), Vector2(130, 330)]), _c(Color("#E3CB9B") if not dusk else Color("#B59A83")))


func _cloud(at: Vector2, scale_by: float) -> void:
	var white := Color(1, 1, 1, 0.75 * life)
	for puff: Vector3 in [Vector3(-18, 2, 11), Vector3(0, -4, 16), Vector3(18, 2, 11)]:
		Smooth.circle(self, at + Vector2(puff.x, puff.y) * scale_by, puff.z * scale_by, white)


func _tree(at: Vector2, scale_by: float) -> void:
	draw_rect(Rect2(at.x - 3, at.y - 8, 6, 20), _c(Color("#7A5236")))
	for tier in 3:
		var y := at.y - 4.0 - tier * 15.0 * scale_by
		var half := (21.0 - tier * 5.0) * scale_by
		Smooth.polygon(self, PackedVector2Array([Vector2(at.x - half, y), Vector2(at.x, y - 26.0 * scale_by), Vector2(at.x + half, y)]), _c(Color("#3F7F56").lightened(tier * 0.07)))


func _flowers() -> void:
	if life <= 0.02:
		return
	var colours := [Color("#FF8FA8"), Color("#FFD35C"), Color("#FFFFFF"), Color("#C79BF2")]
	for i in 14:
		var side := -1.0 if i % 2 == 0 else 1.0
		var at := Vector2(200.0 + side * (62.0 + (i / 2) * 20.0), 262.0 + fposmod(i * 17.0, 26.0))
		var sway := sin(_time * 1.7 + i) * 1.6
		var grown := clampf(life * 2.2 - i * 0.08, 0.0, 1.0)
		var head := at + Vector2(sway, -13.0 * grown)
		draw_line(at, head, Color("#4E8A45"), 2.0, true)
		for petal in 5:
			Smooth.circle(self, head + Vector2.from_angle(petal * TAU / 5.0) * 3.4 * grown, 2.7 * grown, colours[i % 4])
		Smooth.circle(self, head, 2.2 * grown, Color("#F2A93B"))


func _clump(i: int) -> void:
	var at := Vector2(_clumps[i].x, _clumps[i].y)
	var r := _clumps[i].z * _cover[i]
	Smooth.circle(self, at + Vector2(0, 2.5), r, MOSS[0].darkened(0.25))
	Smooth.circle(self, at + Vector2(-r * 0.45, r * 0.15), r * 0.72, MOSS[0])
	Smooth.circle(self, at + Vector2(r * 0.4, 0), r * 0.7, MOSS[1])
	Smooth.circle(self, at + Vector2(-r * 0.1, -r * 0.35), r * 0.55, MOSS[2])
	if i % 4 == 0:
		for n in 3:
			Smooth.polygon(self, Glyph.leaf_points(at + Vector2(sin(n * 2.0) * 4.0, r + n * 8.0), 10.0, 1.2 + n * 0.7), MOSS[1])


# ---------- parts ----------

func _wall(rect: Rect2, colour: Color) -> void:
	Smooth.rounded_rect(self, rect, 5.0, _c(colour))
	draw_rect(Rect2(rect.position + Vector2(rect.size.x * 0.72, 4), Vector2(rect.size.x * 0.28 - 3.0, rect.size.y - 6)), Color(0.35, 0.2, 0.1, 0.1))
	draw_rect(Rect2(rect.position.x + 2, rect.end.y - 12, rect.size.x - 4, 12), _c(Color("#A39A8C")))


## A pitched roof with rows of shingles and a lit left edge.
func _roof(left: float, right: float, peak: float, eave: float, colour: Color) -> void:
	var middle := (left + right) / 2.0
	Smooth.polygon(self, PackedVector2Array([Vector2(left, eave + 7), Vector2(middle, peak + 5), Vector2(right, eave + 7)]), _c(colour.darkened(0.4)))
	Smooth.polygon(self, PackedVector2Array([Vector2(left, eave), Vector2(middle, peak), Vector2(right, eave)]), _c(colour))
	var rows := int((eave - peak) / 13.0)
	for row in range(1, rows + 1):
		var y := peak + row * (eave - peak) / (rows + 1.0)
		var half := (right - left) / 2.0 * (y - peak) / (eave - peak) - 4.0
		var x := -half
		while x < half - 6.0:
			draw_arc(Vector2(middle + x + 6.0, y), 6.0, 0.15, PI - 0.15, 8, _c(colour.darkened(0.2)), 2.0, true)
			x += 12.0
	draw_line(Vector2(left + 5, eave - 3), Vector2(middle, peak + 1), Color(1, 1, 1, 0.12 + 0.22 * life), 3.0, true)


func _window(rect: Rect2, box := false) -> void:
	var glow := life * (0.9 + 0.1 * sin(_time * 2.3 + rect.position.x))
	if life > 0.05:
		Smooth.glow(self, rect, 6.0, Color(1.0, 0.8, 0.4, 0.5 * glow), 11.0)
	Smooth.rounded_rect(self, rect.grow(3.5), 6.0, _c(Color("#7C4E30")))
	Smooth.rounded_rect(self, rect, 4.0, Color("#2C3A3B").lerp(Color("#FFD775"), glow))
	draw_line(Vector2(rect.get_center().x, rect.position.y), Vector2(rect.get_center().x, rect.end.y), _c(Color("#7C4E30")), 2.5)
	draw_line(Vector2(rect.position.x, rect.get_center().y), Vector2(rect.end.x, rect.get_center().y), _c(Color("#7C4E30")), 2.5)
	if box:
		draw_rect(Rect2(rect.position.x - 6, rect.end.y + 5, rect.size.x + 12, 8), _c(Color("#A8673C")))
		for i in 5:
			var at := Vector2(rect.position.x - 2 + i * (rect.size.x + 4) / 4.0, rect.end.y + 3)
			Smooth.circle(self, at, 4.6 * life, Color("#5FA050"))
			Smooth.circle(self, at + Vector2(0, -3), 3.3 * life, Color("#FF8FA8") if i % 2 == 0 else Color("#FFF1C9"))


func _door(centre: float, width: float, height: float, colour: Color) -> void:
	var rect := Rect2(centre - width / 2.0, GROUND - height, width, height)
	for grow: float in [4.0, 0.0]:
		var shade := _c(Color("#6B4229") if grow > 0.0 else colour)
		Smooth.circle(self, Vector2(centre, rect.position.y), width / 2.0 + grow, shade)
		draw_rect(Rect2(rect.position.x - grow, rect.position.y, width + grow * 2.0, height), shade)
	for x: float in [-width * 0.17, width * 0.17]:
		draw_line(Vector2(centre + x, rect.position.y - width * 0.35), Vector2(centre + x, GROUND), _c(colour.darkened(0.25)), 1.6)
	Smooth.circle(self, Vector2(centre + width * 0.3, rect.position.y + height * 0.45), 2.4, _c(Color("#FFD36B")))


func _chimney(x: float, y: float) -> void:
	if life > 0.3:
		for i in 5:
			var t := fposmod(_time * 0.22 + i / 5.0, 1.0)
			Smooth.circle(self, Vector2(x + 9 + sin(t * 5.0 + _time * 0.4) * 9.0 * t, y - 8.0 - t * 58.0), 4.0 + t * 11.0, Color(1, 1, 1, 0.5 * (1.0 - t) * life))
	draw_rect(Rect2(x, y, 18, 46), _c(Color("#B0705A")))
	for row in 3:
		draw_line(Vector2(x, y + 11 + row * 10), Vector2(x + 18, y + 11 + row * 10), _c(Color("#8A5242")), 1.5)
	Smooth.rounded_rect(self, Rect2(x - 3, y - 4, 24, 8), 2.0, _c(Color("#8A5242")))


# ---------- buildings ----------

func _cottage() -> void:
	_chimney(262, 88)
	_wall(Rect2(104, 154, 192, GROUND - 154), Color("#FFF0D2"))
	for x: float in [104.0, 288.0]:
		draw_rect(Rect2(x, 156, 8, GROUND - 156), _c(Color("#9A6A42")))
	_roof(82, 318, 74, 162, accent)
	Smooth.circle(self, Vector2(200, 128), 15, _c(Color("#7C4E30")))
	Smooth.circle(self, Vector2(200, 128), 11, Color("#2C3A3B").lerp(Color("#FFD775"), life))
	_window(Rect2(126, 184, 34, 28), true)
	_window(Rect2(240, 184, 34, 28), true)
	_door(200, 34, 46, Color("#4F9A8C"))


func _well() -> void:
	for x: float in [148.0, 242.0]:
		draw_rect(Rect2(x, 126, 10, 84), _c(Color("#8F6040")))
	draw_line(Vector2(158, 146), Vector2(242, 146), _c(Color("#6F4830")), 7.0)
	var dip := 178.0 + sin(_time * 1.1) * 4.0 * life
	draw_line(Vector2(200, 146), Vector2(200, dip), _c(Color("#D9C08C")), 2.5)
	Smooth.polygon(self, PackedVector2Array([Vector2(188, dip), Vector2(212, dip), Vector2(208, dip + 19), Vector2(192, dip + 19)]), _c(Color("#A8673C")))
	_roof(122, 278, 74, 130, accent)
	Smooth.ellipse(self, Vector2(200, 204), Vector2(72, 15), _c(Color("#8C8F8D")))
	Smooth.ellipse(self, Vector2(200, 205), Vector2(58, 10), Color("#25393B").lerp(Color("#3FA9CF"), life))
	for i in 3:
		var shine := fposmod(_time * 0.3 + i / 3.0, 1.0)
		draw_arc(Vector2(200, 205), 8.0 + shine * 40.0, 0.2, PI - 0.2, 14, Color(1, 1, 1, 0.0 if shine > 0.24 else 0.5 * life * (1.0 - shine * 4.0)), 1.5, true)
	draw_rect(Rect2(128, 205, 144, 36), _c(Color("#B9B7AE")))
	Smooth.ellipse(self, Vector2(200, 241), Vector2(72, 12), _c(Color("#B9B7AE")))
	for row in 3:
		for column in 6:
			var x := 131.0 + column * 24.0 + (row % 2) * 10.0
			if x + 20.0 < 272.0:
				Smooth.rounded_rect(self, Rect2(x, 210 + row * 13, 20, 10), 3.0, _c(Color("#CFCBBE").darkened(0.05 * ((row + column) % 3))))
	if life > 0.5:
		for i in 2:
			var bob := maxf(0.0, sin(_time * 3.0 + i * 2.0)) * 3.0
			var at := Vector2([112.0, 292.0][i], 246.0 - bob)
			Smooth.ellipse(self, at, Vector2(9, 7), Color("#DDE4EA"))
			Smooth.circle(self, at + Vector2([6.0, -6.0][i], -7), 4.5, Color("#B8C6D2"))


func _bakery() -> void:
	_chimney(116, 86)
	_wall(Rect2(86, 142, 228, GROUND - 142), Color("#FFE3C2"))
	_roof(68, 332, 72, 148, accent.darkened(0.12))
	_window(Rect2(108, 188, 92, 36))
	for i in 4:
		var at := Vector2(121.0 + i * 22.0, 217.0)
		Smooth.ellipse(self, at, Vector2(10, 6.5), _c(Color("#C9782F")))
		draw_line(at + Vector2(-3, -4), at + Vector2(1, 2), _c(Color("#F5C987")), 2.0, true)
	_door(264, 36, 48, Color("#B8543F"))
	for i in 12:
		var x := 92.0 + i * 18.0
		var stripe := _c(Color("#FFF8EC") if i % 2 == 0 else accent)
		draw_rect(Rect2(x, 160, 18, 17), stripe)
		Smooth.circle(self, Vector2(x + 9, 177), 9.0, stripe)
	var swing := sin(_time * 1.4) * 0.07 * life
	var sign_at := Vector2(200, 122) + Vector2(sin(swing) * 20.0, 0)
	Smooth.circle(self, sign_at, 19, _c(Color("#7C4E30")))
	Smooth.circle(self, sign_at, 15, _c(Color("#FFF1D0")))
	Smooth.ellipse(self, sign_at, Vector2(10, 6), _c(Color("#D98A3A")))


func _mill() -> void:
	Smooth.polygon(self, PackedVector2Array([Vector2(160, 110), Vector2(240, 110), Vector2(264, GROUND), Vector2(136, GROUND)]), _c(Color("#FFF3DC")))
	Smooth.polygon(self, PackedVector2Array([Vector2(222, 110), Vector2(240, 110), Vector2(264, GROUND), Vector2(236, GROUND)]), Color(0.35, 0.2, 0.1, 0.1))
	Smooth.polygon(self, PackedVector2Array([Vector2(139, 232), Vector2(261, 232), Vector2(264, GROUND), Vector2(136, GROUND)]), _c(Color("#A39A8C")))
	Smooth.polygon(self, PackedVector2Array([Vector2(146, 114), Vector2(166, 78), Vector2(200, 62), Vector2(234, 78), Vector2(254, 114)]), _c(accent))
	_window(Rect2(188, 160, 24, 24), true)
	_door(200, 32, 32, Color("#5C86A8"))
	var hub := Vector2(200, 104)
	for sail in 4:
		var turn := 0.4 + sail * PI / 2.0 + _time * 0.7 * life
		var along := Vector2.from_angle(turn)
		var across := along.orthogonal()
		draw_line(hub, hub + along * 86.0, _c(Color("#7C4E30")), 5.0, true)
		Smooth.polygon(self, PackedVector2Array([hub + along * 22.0, hub + along * 84.0, hub + along * 84.0 + across * 21.0, hub + along * 22.0 + across * 17.0]), _c(Color("#FFFDF4")))
		for bar in 5:
			var from := hub + along * (22.0 + bar * 15.5)
			draw_line(from, from + across * (17.0 + bar), _c(Color("#B58A5E")), 1.6, true)
	Smooth.circle(self, hub, 8, _c(Color("#5E3A24")))
	Smooth.circle(self, hub, 3.5, _c(Color("#FFD36B")))


func _telescope() -> void:
	_wall(Rect2(136, 146, 128, GROUND - 146), Color("#D9D4E6"))
	for row in 5:
		for column in 4:
			if (row + column) % 2 == 0:
				Smooth.rounded_rect(self, Rect2(144.0 + column * 30.0, 156 + row * 15, 22, 9), 2.0, _c(Color("#C2BBD6")))
	var tip := Vector2(284, 62) + Vector2(0, sin(_time * 0.6) * 4.0 * life)
	draw_line(Vector2(206, 118), tip, _c(Color("#8A6426")), 25.0, true)
	draw_line(Vector2(206, 118), tip, _c(Color("#E9BC5A")), 19.0, true)
	draw_line(Vector2(210, 113), tip + Vector2(-3, -5), Color(1, 1, 1, 0.4 * life), 3.5, true)
	var along := (tip - Vector2(206, 118)).normalized()
	draw_line(tip - along * 4.0, tip + along * 7.0, _c(Color("#8A6426")), 30.0, true)
	Smooth.circle(self, tip + along * 8.0, 9.0, Color(0.7, 0.92, 1.0, 0.75 * life))
	var dome := PackedVector2Array()
	for i in 25:
		dome.append(Vector2(200, 148) + Vector2(-cos(i * PI / 24.0) * 74.0, -sin(i * PI / 24.0) * 62.0))
	Smooth.polygon(self, dome, _c(accent))
	for rib: float in [-0.55, 0.0, 0.55]:
		draw_line(Vector2(200 + rib * 74.0, 147), Vector2(200 + rib * 26.0, 90), _c(accent.darkened(0.22)), 2.5, true)
	draw_arc(Vector2(200, 148), 66, PI * 1.08, PI * 1.38, 14, Color(1, 1, 1, 0.35 * life), 4.0, true)
	Smooth.rounded_rect(self, Rect2(122, 144, 156, 11), 4.0, _c(Color("#8E84B0")))
	_window(Rect2(150, 184, 24, 28))
	_window(Rect2(226, 184, 24, 28))
	_door(200, 30, 42, Color("#5B57A6"))


func _workshop() -> void:
	_wall(Rect2(96, 146, 208, GROUND - 146), Color("#C99A6B"))
	for i in 7:
		draw_line(Vector2(124.0 + i * 26.0, 150), Vector2(124.0 + i * 26.0, 234), _c(Color("#A97B50")), 1.8)
	_roof(72, 328, 78, 152, accent)
	_window(Rect2(116, 182, 48, 38))
	_window(Rect2(236, 182, 48, 38))
	_door(200, 40, 50, Color("#6B3F2A"))
	var colours := [Color("#FF8A5C"), Color("#FFD35C"), Color("#8FE0B0"), Color("#FF9FC0"), Color("#8CC8FF")]
	var cord := PackedVector2Array()
	for i in 21:
		var t := i / 20.0
		cord.append(Vector2(lerpf(76.0, 324.0, t), 156.0 + sin(t * PI) * 14.0))
	draw_polyline(cord, _c(Color("#4A3222")), 2.0, true)
	for i in 5:
		var at := cord[2 + i * 4] + Vector2(sin(_time * 1.5 + i) * 2.5 * life, 13)
		var light := life * (0.85 + 0.15 * sin(_time * 3.0 + i * 1.7))
		for ring in 3:
			Smooth.circle(self, at, 13.0 + ring * 7.0, Color(colours[i], 0.15 * light))
		Smooth.ellipse(self, at, Vector2(8.5, 10.5), _c(colours[i]))
		Smooth.ellipse(self, at + Vector2(0, 1), Vector2(4.0, 6.0), Color(1, 0.97, 0.8, 0.85 * light))
		draw_rect(Rect2(at.x - 5, at.y - 12, 10, 3.5), _c(Color("#4A3222")))
