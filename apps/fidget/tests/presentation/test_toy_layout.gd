extends TestSuite
## Every toy fits every screen people really have, at one steady size on big ones.

## Pixels and dpi: small old phone, test phone, tall phone, foldable shut and
## open, small tablet, big tablet, and the last ones on their side.
const SCREENS := [
	[Vector2(480, 800), 240.0], [Vector2(720, 1612), 280.0], [Vector2(1440, 3120), 560.0],
	[Vector2(904, 2316), 420.0], [Vector2(1812, 2176), 420.0], [Vector2(800, 1280), 213.0],
	[Vector2(1600, 2560), 320.0], [Vector2(2560, 1600), 320.0], [Vector2(2176, 1812), 420.0], [Vector2(320, 480), 160.0],
]


## Half sizes of the toys (m).
var _reaches := [SpinnerToy.new(null, null, null).reach(), CradleToy.new(null, null, null).reach()]


func test_the_toys_fit_and_clears_the_buttons_everywhere() -> void:
	for screen: Array in SCREENS:
		var units: Vector2 = screen[0] / DeviceScreen.scale_of(screen[0], screen[1])
		var safe := Rect2(Vector2(0, 30), units - Vector2(0, 30))
		for reach: Vector2 in _reaches:
			_check(screen[0], safe, reach)


func _check(screen: Vector2, safe: Rect2, reach: Vector2) -> void:
	var layout := ToyLayout.on(safe, reach)
	var toy := Rect2(layout.centre - reach * layout.scale, reach * layout.scale * 2.0)
	expect_true(safe.encloses(toy), "%s: the toy is on the screen" % screen)
	expect_true(not toy.intersects(layout.bar), "%s: the buttons are beside it" % screen)
	expect_true(safe.encloses(layout.bar) and safe.encloses(layout.gear) and safe.encloses(layout.home) and not layout.home.intersects(layout.gear), "%s: the buttons are on the screen" % screen)
	expect_true(toy.size.x > 180.0, "%s: big enough to flick, %.0f" % [screen, toy.size.x])
	var swatches := 5 * 56.0 + 4 * 10.0
	expect_true((layout.bar.size.y if layout.bar_upright else layout.bar.size.x) >= swatches, "%s: all materials fit" % screen)


func test_a_tablet_shows_it_near_its_real_size() -> void:
	var layout := ToyLayout.on(Rect2(0, 0, 1280, 1600), Vector2(0.04, 0.04))
	expect_eq(layout.scale, DeviceScreen.UNITS_PER_METRE * 1.25)


func test_a_touch_becomes_metres_with_y_up() -> void:
	var layout := ToyLayout.on(Rect2(0, 0, 400, 800), Vector2(0.04, 0.04))
	expect_eq(layout.to_metres(layout.centre), Vector2.ZERO)
	var above := layout.to_metres(layout.centre - Vector2(0, layout.scale * 0.03))
	expect_true(above.distance_to(Vector2(0, 0.03)) < 0.0001, "%s" % above)


func test_a_strange_dpi_still_gives_a_usable_screen() -> void:
	for dpi: float in [0.0, 72.0, 5000.0]:
		var units := 720.0 / DeviceScreen.scale_of(Vector2(720, 1600), dpi)
		expect_true(units >= 319.0 and units <= 1441.0, "%s dpi: %.0f across" % [dpi, units])


## The shader repeats SpinnerShape's numbers; they must stay the same.
func test_the_shader_and_the_baked_blur_share_one_shape() -> void:
	var code := FileAccess.get_file_as_string("res://src/presentation/spinner/spinner.gdshaderinc")
	var shape: Dictionary = (load("res://src/presentation/spinner/spinner_shape.gd") as Script).get_script_constant_map()
	var found := RegEx.create_from_string("const float (\\w+) = ([\\d.]+);").search_all(code)
	var matched := 0
	for hit in found:
		if shape.has(hit.get_string(1)):
			matched += 1
			expect_true(is_equal_approx(shape[hit.get_string(1)], hit.get_string(2).to_float()), hit.get_string(1))
	expect_true(matched >= 12, "compared %d numbers" % matched)
