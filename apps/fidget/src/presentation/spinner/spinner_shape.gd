class_name SpinnerShape
extends RefCounted
## The spinner's surface seen from straight above. Lengths are shares of HALF
## (metres), so the picture and the physics describe the same object.
## spinner.gdshader draws the sharp spinner from the same formulas, so it is
## crisp on any screen; tools/bake_spinner.gd uses these for the blurred one.
## Change a number here: change it there, then bake again.

## Half the side of the square the shape lives in (m). Arms reach 0.0405 m.
const HALF := 0.044

const LOBE_AT := 0.58
const LOBE_RADIUS := 0.34
const HUB_RADIUS := 0.40
const NECK_BLEND := 0.16
const THICK := 0.12
const EDGE := 0.075
## A polished ring pressed into each arm, round a glowing inlay.
const RING_OUTER := 0.205
const RING_INNER := 0.128
const RING_HIGH := 0.045
const INLAY_LOW := 0.074
const INLAY_DOME := 0.035
## The bearing's outer race; inside it are the balls and the still cap.
const RACE_OUTER := 0.345
const RACE_INNER := 0.300
const RACE_HIGH := 0.022
const SEAM := 0.018
const SEAM_DEEP := 0.02

enum Part { BODY, RING, GLOW, INSIDE }


## Distance to the outline: negative inside.
static func outline(p: Vector2) -> float:
	var arm := _arm(p)
	var a := p.length() - HUB_RADIUS
	var b := p.distance_to(arm) - LOBE_RADIUS
	var h := maxf(NECK_BLEND - absf(a - b), 0.0) / NECK_BLEND
	return minf(a, b) - h * h * NECK_BLEND * 0.25


## [height, Part] at a point inside the outline.
static func surface(p: Vector2) -> Array:
	var middle := p.length()
	if middle < RACE_INNER:
		return [THICK * 0.3, Part.INSIDE]
	if middle < RACE_OUTER:
		return [THICK + RACE_HIGH * _bump((middle - RACE_INNER) / (RACE_OUTER - RACE_INNER)), Part.RING]
	var far := p.distance_to(_arm(p))
	if far < RING_INNER:
		return [INLAY_LOW + INLAY_DOME * (1.0 - pow(far / RING_INNER, 2.0)), Part.GLOW]
	if far < RING_OUTER:
		return [THICK + RING_HIGH * _bump((far - RING_INNER) / (RING_OUTER - RING_INNER)), Part.RING]
	var u := 1.0 - clampf(-outline(p) / EDGE, 0.0, 1.0)
	var height := THICK * sqrt(maxf(0.0, 1.0 - u * u))
	height -= SEAM_DEEP * (_bump((far - RING_OUTER) / SEAM) + _bump((middle - RACE_OUTER) / SEAM))
	return [height, Part.BODY]


## The centre of the arm nearest to a point.
static func _arm(p: Vector2) -> Vector2:
	var third := TAU / 3.0
	return Vector2.from_angle(PI / 2.0 + roundf((p.angle() - PI / 2.0) / third) * third) * LOBE_AT


## A half circle across 0..1, nothing outside it.
static func _bump(t: float) -> float:
	var u := clampf(t, 0.0, 1.0) * 2.0 - 1.0
	return sqrt(maxf(0.0, 1.0 - u * u))
