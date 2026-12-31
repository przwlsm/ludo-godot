class_name ToyLayout
extends RefCounted
## Where the toy and the buttons go, on any shape of screen. In layout units.

const BAR := 84.0  # room for the material buttons
const EDGE := 8.0
const CORNER := 48.0
## A toy a little bigger than life is nicer to hold on a tablet; more isn't.
const MOST_OF_LIFE := 1.25

var centre := Vector2.ZERO
## Layout units in one real metre of the toy.
var scale := 1000.0
var bar := Rect2()
var bar_upright := false
var home := Rect2()
var gear := Rect2()


## `reach`: half the toy's width and height in metres.
static func on(safe: Rect2, reach: Vector2) -> ToyLayout:
	var layout := ToyLayout.new()
	var wide := safe.size.x > safe.size.y * 1.05
	var room := safe.size - Vector2.ONE * 2.0 * EDGE
	# The same room is kept on both sides, so the toy sits in the middle.
	if wide:
		room.x -= 2.0 * BAR
	else:
		room.y -= 2.0 * BAR
	layout.centre = safe.get_center()
	var fits := minf(room.x * 0.5 / reach.x, room.y * 0.5 / reach.y)
	layout.scale = clampf(fits, 100.0, DeviceScreen.UNITS_PER_METRE * MOST_OF_LIFE)
	layout.bar_upright = wide
	layout.bar = Rect2(safe.end.x - BAR, safe.position.y, BAR, safe.size.y) if wide \
		else Rect2(safe.position.x, safe.end.y - BAR, safe.size.x, BAR)
	var corner := Vector2.ONE * CORNER
	layout.home = Rect2(safe.position + Vector2.ONE * EDGE, corner)
	layout.gear = Rect2(safe.position + (Vector2(EDGE, EDGE * 2.0 + CORNER) if wide else Vector2(safe.size.x - CORNER - EDGE, EDGE)), corner)
	return layout


## Inside a well of the home page, somewhere on the screen.
static func in_well(well: Rect2, reach: Vector2) -> ToyLayout:
	var layout := ToyLayout.new()
	layout.centre = well.get_center()
	layout.scale = minf(well.size.x / reach.x, well.size.y / reach.y) * 0.5 * 0.80
	return layout


## Part of the way from one place to another; sizes grow evenly to the eye.
static func between(from: ToyLayout, to: ToyLayout, share: float) -> ToyLayout:
	var layout := ToyLayout.new()
	layout.centre = from.centre.lerp(to.centre, share)
	layout.scale = from.scale * pow(to.scale / from.scale, share)
	return layout


## A place on the screen as metres from the toy's centre, y up.
func to_metres(at: Vector2) -> Vector2:
	return (at - centre) * Vector2(1.0, -1.0) / scale
