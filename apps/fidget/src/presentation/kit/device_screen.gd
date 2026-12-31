class_name DeviceScreen
extends RefCounted
## Makes one layout unit the same real size everywhere: 1/160 inch, as Android's
## dp. Text and buttons then suit a finger on a small phone and on a big tablet,
## and a toy can be drawn at its true size.

const UNITS_PER_INCH := 160.0
const UNITS_PER_METRE := UNITS_PER_INCH / 0.0254
## Even a tiny or oddly described screen keeps at least this many units across.
const LEAST_ACROSS := 320.0
## From here on it is a tablet or an open foldable: used at any angle.
const TABLET_ACROSS := 600.0


## How many pixels one unit takes.
static func scale_of(pixels: Vector2, dpi: float) -> float:
	var across := maxf(1.0, minf(pixels.x, pixels.y))
	var by_size := dpi / UNITS_PER_INCH if dpi > 0.0 else 1.0
	return clampf(by_size, 0.5, maxf(0.5, across / LEAST_ACROSS))


static func is_tablet(units: Vector2) -> bool:
	return minf(units.x, units.y) >= TABLET_ACROSS


## The part of the window free of camera holes and rounded corners, in units.
static func safe_part(window: Window) -> Rect2:
	var whole := Rect2(Vector2.ZERO, window.get_visible_rect().size)
	if not OS.has_feature("mobile"):
		return whole
	var pixels := Vector2(window.size)
	var safe := Rect2(DisplayServer.get_display_safe_area())
	if safe.size.x < 1.0 or safe.size.y < 1.0 or pixels.x < 1.0:
		return whole
	var units := whole.size.x / pixels.x
	return Rect2((safe.position - Vector2(window.position)) * units, safe.size * units).intersection(whole)
