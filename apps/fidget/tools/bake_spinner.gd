extends SceneTree
## Bakes the spinning spinner's blur from SpinnerShape:
##   godot --headless --path . -s res://tools/bake_spinner.gd
## Both pictures hold one band per blur width, side by side: angle across (a
## third of a turn, plus one column each side so it wraps), distance down.
##   swept_parts.png  coverage, ring, glow
##   swept_slope.png  slope outwards, slope along the turn, steepness, shade

const WIDTHS := [2.0, 4.0, 7.0, 11.0, 17.0, 26.0, 39.0, 58.0, 84.0, 120.0]  # degrees; same list in the shader
const FINE := 240  # angles worked out
const ANGLES := 120  # angles stored
const RINGS := 512
const BAND := ANGLES + 2
const VALUES := 7
const OUT := "res://assets/spinner/"

var _polar := PackedFloat32Array()


func _initialize() -> void:
	var started := Time.get_ticks_msec()
	_polar.resize(FINE * RINGS * VALUES)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(_look_along, RINGS))
	_sweep()
	print("baked in %d ms" % (Time.get_ticks_msec() - started))
	quit()


## One distance from the centre, all the way round one arm.
func _look_along(r: int) -> void:
	for a in FINE:
		var out := Vector2.from_angle((a + 0.5) / FINE * TAU / 3.0)
		var p := out * (r + 0.5) / RINGS
		var cover := clampf(0.5 - SpinnerShape.outline(p) * RINGS, 0.0, 1.0)
		if cover <= 0.0:
			continue
		var here := SpinnerShape.surface(p)
		var e := 0.002
		var side := out.orthogonal() * -1.0
		var outwards: float = (SpinnerShape.surface(p + out * e)[0] - SpinnerShape.surface(p - out * e)[0]) / (2.0 * e)
		var along: float = (SpinnerShape.surface(p + side * e)[0] - SpinnerShape.surface(p - side * e)[0]) / (2.0 * e)
		var slope := Vector2(outwards, along)
		slope /= sqrt(1.0 + slope.length_squared())
		var higher := 0.0
		for k in 6:
			higher += clampf((SpinnerShape.surface(p + Vector2.from_angle(k * TAU / 6.0) * 0.03)[0] - here[0]) / 0.03, 0.0, 1.5)
		var at := (r * FINE + a) * VALUES
		_polar[at] = cover
		_polar[at + 1] = cover if here[1] == SpinnerShape.Part.RING else 0.0
		_polar[at + 2] = cover if here[1] == SpinnerShape.Part.GLOW else 0.0
		_polar[at + 3] = cover * slope.x
		_polar[at + 4] = cover * slope.y
		_polar[at + 5] = cover * slope.length()
		_polar[at + 6] = cover * clampf(1.0 - higher / 5.0, 0.2, 1.0)


func _sweep() -> void:
	var wide := BAND * WIDTHS.size()
	var parts := PackedByteArray()
	var slopes := PackedByteArray()
	parts.resize(wide * RINGS * 3)
	slopes.resize(wide * RINGS * 4)
	for band in WIDTHS.size():
		var span := roundi(WIDTHS[band] / 120.0 * FINE)
		for r in RINGS:
			for a in BAND:
				var sum := PackedFloat32Array()
				sum.resize(VALUES)
				var middle := (a - 1) * 2 + 1
				for i in span:
					var at := (r * FINE + posmod(middle + i - span / 2, FINE)) * VALUES
					for k in VALUES:
						sum[k] += _polar[at + k]
				var share := 1.0 / maxf(sum[0], 0.0001)
				var to := r * wide + band * BAND + a
				parts[to * 3] = _byte(sum[0] / span)
				parts[to * 3 + 1] = _byte(sum[1] * share)
				parts[to * 3 + 2] = _byte(sum[2] * share)
				slopes[to * 4] = _byte(sum[3] * share * 0.5 + 0.5)
				slopes[to * 4 + 1] = _byte(sum[4] * share * 0.5 + 0.5)
				slopes[to * 4 + 2] = _byte(sum[5] * share)
				slopes[to * 4 + 3] = _byte(sum[6] * share)
	Image.create_from_data(wide, RINGS, false, Image.FORMAT_RGB8, parts).save_png(OUT + "swept_parts.png")
	Image.create_from_data(wide, RINGS, false, Image.FORMAT_RGBA8, slopes).save_png(OUT + "swept_slope.png")


func _byte(value: float) -> int:
	return clampi(roundi(value * 255.0), 0, 255)
