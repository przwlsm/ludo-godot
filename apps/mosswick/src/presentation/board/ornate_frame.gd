class_name OrnateFrame
## The Firefly Forest board frame: dark carved stone with a double gold trim,
## gold scrollwork, jewels in the corners, glowing rune medallions in the
## middle of each side, and the forest growing over it (moss, ferns, crystals,
## little mushrooms). BoardView draws it behind the tiles; `time` makes the
## runes and jewels breathe and the ferns sway. Sizes are in `u`, a hundredth
## of the frame's width, so it looks the same at any size.

const MOSS := [Color("#24572A"), Color("#346F2F"), Color("#4C8F38"), Color("#6FB548")]
const FERN := Color("#3E8C48")
const CRYSTAL := Color("#A6ECFF")
const RUNE := Color("#FFC867")
const JEWEL := Color("#7FF2DE")
const CAP := Color("#E2A66A")
## How far the stone band reaches in from the edge, in u (the pool starts here).
const BAND := 7.0
## Rune strokes in a unit box (-1..1), one per side: top, right, bottom, left.
const RUNES := [
	[[Vector2(-0.45, -1), Vector2(-0.45, 1)], [Vector2(-0.45, -1), Vector2(0.45, -0.5), Vector2(-0.45, 0)], [Vector2(-0.45, 0), Vector2(0.5, 1)]],
	[[Vector2(0, 1), Vector2(0, -1)], [Vector2(0, -0.15), Vector2(-0.6, -0.85)], [Vector2(0, -0.15), Vector2(0.6, -0.85)]],
	[[Vector2(0, -1), Vector2(0.6, -0.3), Vector2(0, 0.4), Vector2(-0.6, -0.3), Vector2(0, -1)], [Vector2(0, 0.4), Vector2(0.6, 1)], [Vector2(0, 0.4), Vector2(-0.6, 1)]],
	[[Vector2(-0.4, -1), Vector2(-0.4, 1)], [Vector2(-0.4, -1), Vector2(0.45, -0.5)], [Vector2(-0.4, -0.3), Vector2(0.45, 0.2)]],
]


static func draw(ci: CanvasItem, tray: Rect2, pool: Rect2, theme: BoardTheme, time: float) -> void:
	var u := tray.size.x / 100.0
	var trim := theme.trim
	# A faint magic glow around it and a shadow under it.
	Smooth.glow(ci, tray, 5.0 * u, Color("#3FE0C8", 0.22), 4.0 * u)
	Smooth.rounded_rect(ci, Rect2(tray.position + Vector2(0, 1.6 * u), tray.size), 5.0 * u, Color(0, 0, 0, 0.5))
	# Carved stone, the outer gold line, and a faint light along the top.
	Smooth.rounded_rect(ci, tray, 5.0 * u, theme.tray_dark)
	Smooth.rounded_rect(ci, tray.grow(-0.7 * u), 4.4 * u, theme.tray, maxf(2.0, 0.4 * u), Color(trim, 0.85))
	Smooth.rounded_rect(ci, Rect2(tray.position + Vector2(6 * u, 1.4 * u), Vector2(tray.size.x - 12 * u, 0.5 * u)), 0.25 * u, Color(1, 1, 1, 0.06))
	# The double trim around the pool.
	Smooth.rounded_rect(ci, pool.grow(1.9 * u), 2.3 * u, Color(trim, 0.95))
	Smooth.rounded_rect(ci, pool.grow(1.35 * u), 1.9 * u, theme.tray_dark)
	Smooth.rounded_rect(ci, pool.grow(0.8 * u), 1.5 * u, Color(trim, 0.8))
	Smooth.rounded_rect(ci, pool, 1.3 * u, theme.pool)
	var corners := _corners(tray)
	for corner: Array in corners:
		_scrolls(ci, corner[0], corner[1], corner[2], u, trim)
	_growth(ci, tray, u, time)
	for corner: Array in corners:
		_corner_jewel(ci, corner[0] + (corner[1] + corner[2]) * 3.4 * u, u, trim, time)
	var c := tray.get_center()
	var mids := [Vector2(c.x, tray.position.y + 3.4 * u), Vector2(tray.end.x - 3.4 * u, c.y), Vector2(c.x, tray.end.y - 3.4 * u), Vector2(tray.position.x + 3.4 * u, c.y)]
	for i in 4:
		_medallion(ci, mids[i], i % 2 == 1, RUNES[i], u, trim, time + i * 0.8)


## [corner point, along the horizontal edge inwards, along the vertical edge inwards].
static func _corners(tray: Rect2) -> Array:
	return [
		[tray.position, Vector2.RIGHT, Vector2.DOWN],
		[Vector2(tray.end.x, tray.position.y), Vector2.LEFT, Vector2.DOWN],
		[tray.end, Vector2.LEFT, Vector2.UP],
		[Vector2(tray.position.x, tray.end.y), Vector2.RIGHT, Vector2.UP],
	]


## Gold curls and a wavy tendril running from the corner along both edges.
static func _scrolls(ci: CanvasItem, at: Vector2, along: Vector2, down: Vector2, u: float, trim: Color) -> void:
	var gold := Color(trim, 0.9)
	var turn := signf(along.x * down.y)
	for pair: Array in [[along, down], [down, along]]:
		var run: Vector2 = pair[0]
		var across: Vector2 = pair[1]
		var tendril := PackedVector2Array()
		for i in 13:
			var t := i / 12.0
			tendril.append(at + run * (7.5 + 15.0 * t) * u + across * (3.4 + sin(t * TAU) * 0.7) * u)
		Smooth.line(ci, tendril, gold, maxf(1.5, 0.35 * u))
		_spiral(ci, at + run * 23.5 * u + across * 3.4 * u, 1.6 * u, run.angle() + PI, turn * (1.0 if pair[0] == along else -1.0), gold, maxf(1.5, 0.35 * u))
		Smooth.polygon(ci, Glyph.leaf_points(at + run * 13.0 * u + across * 2.2 * u, 2.6 * u, run.angle() - turn * 0.5), Color(trim, 0.75))


static func _spiral(ci: CanvasItem, c: Vector2, r: float, start: float, dir: float, colour: Color, width: float) -> void:
	var points := PackedVector2Array()
	for i in 22:
		var t := i / 21.0
		points.append(c + Vector2.from_angle(start + dir * t * 1.6 * TAU) * r * (1.0 - 0.8 * t))
	Smooth.line(ci, points, colour, width)


static func _corner_jewel(ci: CanvasItem, c: Vector2, u: float, trim: Color, time: float) -> void:
	_diamond(ci, c, Vector2(3.8, 3.8) * u, trim.darkened(0.35))
	_diamond(ci, c + Vector2(0, -0.2 * u), Vector2(3.5, 3.5) * u, trim)
	_diamond(ci, c, Vector2(2.4, 2.4) * u, Color("#0B1A1E"))
	var glow := 0.6 + 0.4 * sin(time * 1.4 + c.x * 0.01)
	Smooth.circle(ci, c, 2.2 * u, Color(JEWEL, 0.18 * glow))
	_diamond(ci, c, Vector2(1.3, 1.3) * u, JEWEL.lerp(Color.WHITE, 0.2 * glow))
	Smooth.circle(ci, c + Vector2(-0.4, -0.4) * u, 0.3 * u, Color(1, 1, 1, 0.9))


## A pointed gold medallion straddling the band, with a rune glowing in it.
static func _medallion(ci: CanvasItem, c: Vector2, upright: bool, rune: Array, u: float, trim: Color, time: float) -> void:
	var radii := Vector2(3.2, 4.6) * u if upright else Vector2(4.6, 3.2) * u
	_diamond(ci, c + Vector2(0, 0.4 * u), radii, Color(0, 0, 0, 0.4))
	_diamond(ci, c, radii, trim)
	_diamond(ci, c, radii - Vector2(0.9, 0.9) * u, Color("#0B1A1E"))
	var glow := 0.55 + 0.45 * sin(time * 1.1)
	var size := 1.25 * u
	for stroke: Array in rune:
		var points := PackedVector2Array()
		for v: Vector2 in stroke:
			points.append(c + v * size)
		Smooth.line(ci, points, Color(RUNE, 0.22 * glow), 0.9 * u)
		Smooth.line(ci, points, RUNE.lerp(Color.WHITE, 0.25 * glow), maxf(1.5, 0.3 * u))


static func _diamond(ci: CanvasItem, c: Vector2, radii: Vector2, colour: Color) -> void:
	Smooth.polygon(ci, PackedVector2Array([c + Vector2(0, -radii.y), c + Vector2(radii.x, 0), c + Vector2(0, radii.y), c + Vector2(-radii.x, 0)]), colour)


# ---------- the forest growing over the frame ----------

static func _growth(ci: CanvasItem, tray: Rect2, u: float, time: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242  # the same moss every frame
	var at := func(x: float, y: float) -> Vector2: return tray.position + Vector2(x, y) * tray.size
	# Ferns under the moss, reaching out past the frame.
	for fern: Array in [[0.03, 0.12, -2.0, 17.0], [0.12, 0.01, -1.75, 13.0], [0.985, 0.8, -0.35, 13.0], [0.02, 0.9, 2.75, 12.0], [0.9, 1.0, 1.2, 10.0]]:
		_fern(ci, at.call(fern[0], fern[1]), fern[2] + sin(time * 0.7 + fern[0] * 9.0) * 0.04, fern[3] * u)
	for cluster: Array in [[0.07, 0.0, -1.9], [0.0, 0.7, PI + 0.3], [1.0, 0.3, -0.25]]:
		_crystals(ci, at.call(cluster[0], cluster[1]), cluster[2], u, time)
	for clump: Array in [
		[0.13, 0.01, 3.6], [0.2, 0.0, 3.0], [0.27, 0.01, 2.6], [0.34, 0.0, 2.0], [0.64, 0.005, 2.4], [0.72, 0.0, 3.2], [0.8, 0.01, 3.4],
		[0.995, 0.14, 3.2], [0.99, 0.22, 2.4], [0.0, 0.24, 3.0], [0.005, 0.32, 2.6], [0.0, 0.4, 2.0], [0.0, 0.62, 2.8], [0.005, 0.7, 2.0],
		[1.0, 0.64, 2.8], [0.995, 0.72, 2.2], [0.995, 0.87, 3.4], [0.12, 1.0, 3.2], [0.2, 0.995, 2.6], [0.3, 1.0, 2.2], [0.66, 1.0, 2.6],
		[0.74, 0.995, 3.0], [0.82, 1.0, 2.6]]:
		_moss(ci, at.call(clump[0], clump[1]), clump[2] * u, rng, u)
	for drip: Array in [[0.0, 0.32], [0.005, 0.66], [1.0, 0.66], [0.15, 1.0], [0.8, 1.0], [0.995, 0.18]]:
		_drips(ci, at.call(drip[0], drip[1]), u, rng, time)
	_mushroom(ci, at.call(0.84, 0.0), 2.0 * u, CAP, 0.0, time)
	_mushroom(ci, at.call(0.87, 0.005), 1.4 * u, CAP, 0.0, time)
	_mushroom(ci, at.call(0.02, 0.86), 1.6 * u, CAP, 0.0, time)
	_mushroom(ci, at.call(1.0, 0.55), 1.8 * u, JEWEL, 1.0, time)
	_mushroom(ci, at.call(1.005, 0.585), 1.2 * u, JEWEL, 1.0, time)
	_mushroom(ci, at.call(0.24, 1.0), 1.4 * u, JEWEL, 1.0, time)


## A soft clump of moss: dark blobs below, lighter ones above, a few specks.
static func _moss(ci: CanvasItem, c: Vector2, r: float, rng: RandomNumberGenerator, u: float) -> void:
	# A cushion: a long low base, then layers of puffs, lighter towards the top.
	Smooth.ellipse(ci, c + Vector2(0, r * 0.15), Vector2(r * 1.5, r * 0.6), MOSS[0])
	for layer in MOSS.size():
		for i in 6:
			var offset := Vector2(rng.randf_range(-1.0, 1.0) * r * 1.1, rng.randf_range(-0.3, 0.4) * r - layer * r * 0.16)
			Smooth.circle(ci, c + offset, r * rng.randf_range(0.3, 0.5) * (1.0 - layer * 0.14), MOSS[layer])
	for i in 7:
		Smooth.circle(ci, c + Vector2(rng.randf_range(-r, r), rng.randf_range(-r, r) * 0.45 - r * 0.3), maxf(1.0, 0.18 * u), Color("#C4EC86", 0.85))


## Little strands of moss hanging down, swaying a touch.
static func _drips(ci: CanvasItem, top: Vector2, u: float, rng: RandomNumberGenerator, time: float) -> void:
	for i in 3:
		var x := rng.randf_range(-2.0, 2.0) * u
		var length := rng.randf_range(2.5, 6.0) * u
		var sway := sin(time * 1.2 + top.x * 0.05 + i) * 0.5 * u
		Smooth.line(ci, PackedVector2Array([top + Vector2(x, 0), top + Vector2(x + sway * 0.5, length * 0.5), top + Vector2(x + sway, length)]), Color(MOSS[1], 0.9), maxf(1.2, 0.3 * u))


static func _fern(ci: CanvasItem, base: Vector2, angle: float, length: float) -> void:
	var points := PackedVector2Array()
	var at := base
	for i in 11:
		points.append(at)
		at += Vector2.from_angle(angle + 0.05 * i) * length / 10.0
	Smooth.line(ci, points, FERN.darkened(0.2), maxf(1.5, length * 0.03))
	for i in range(1, 10):
		var t := i / 10.0
		var dir := (points[i + 1] - points[i]).angle()
		var leaf := length * 0.24 * (1.0 - t * 0.75)
		for side: float in [1.0, -1.0]:
			var leaf_angle := dir + side * 1.0
			Smooth.polygon(ci, Glyph.leaf_points(points[i] + Vector2.from_angle(leaf_angle) * leaf * 0.5, leaf, leaf_angle), FERN.lerp(FERN.lightened(0.25), t))


## A few ice-blue crystal shards with a lit facet, a glow and a glint.
static func _crystals(ci: CanvasItem, base: Vector2, angle: float, u: float, time: float) -> void:
	var glow := 0.5 + 0.5 * sin(time * 1.6 + base.y * 0.03)
	Smooth.circle(ci, base, 5.0 * u, Color(CRYSTAL, 0.08 + 0.06 * glow))
	for shard: Array in [[-0.45, 4.2, 1.1], [0.0, 6.0, 1.4], [0.5, 3.6, 1.0]]:
		var dir := Vector2.from_angle(angle + shard[0])
		var side := dir.orthogonal()
		var length: float = shard[1] * u
		var width: float = shard[2] * u
		var tip := base + dir * length
		var body := PackedVector2Array([base - side * width * 0.6, base + dir * length * 0.75 - side * width, tip, base + dir * length * 0.75 + side * width, base + side * width * 0.6])
		Smooth.polygon(ci, body, Color(CRYSTAL.darkened(0.15), 0.92))
		Smooth.polygon(ci, PackedVector2Array([base, base + dir * length * 0.75 - side * width, tip]), Color(1, 1, 1, 0.45))
	var spark := base + Vector2.from_angle(angle) * 6.0 * u
	var flash := pow(maxf(0.0, sin(time * 0.9 + base.x * 0.02)), 8.0)
	if flash > 0.05:
		Smooth.polygon(ci, Smooth.star(spark, 1.6 * u * flash, 0.25), Color(1, 1, 1, flash))


## A tiny mushroom: tan on the frame, or one that glows (`glows` 1).
static func _mushroom(ci: CanvasItem, foot: Vector2, cap: float, colour: Color, glows: float, time: float) -> void:
	var top := foot + Vector2(0, -cap * 1.2)
	if glows > 0.0:
		var pulse := 0.6 + 0.4 * sin(time * 1.3 + foot.y * 0.05)
		Smooth.circle(ci, top, cap * 2.2, Color(colour, 0.12 * pulse))
	Smooth.line(ci, PackedVector2Array([foot, top]), Color("#F1E4CC"), cap * 0.4)
	var dome := PackedVector2Array()
	for i in 13:
		var a := PI + PI * i / 12.0
		dome.append(top + Vector2(cos(a) * cap, sin(a) * cap * 0.75))
	Smooth.polygon(ci, dome, colour)
	Smooth.circle(ci, top + Vector2(-cap * 0.35, -cap * 0.35), cap * 0.16, Color(1, 1, 1, 0.75))
