class_name CirclingSense
extends RefCounted
## Feels a hand going round in circles. A tilt or a push that comes from ever
## another side is a circle; shaking to and fro is none.

const SMOOTH := 0.035  # s
const REMEMBERS := 0.20  # s
const FAINT := 0.12  # weaker than this has no direction

var circling := 0.0  # circles a second, left round counted as more
var effort := 0.0  # 0..1

var _seen := Vector2.ZERO


## `push`: from where the hand acts now, 1 for a firm one.
func feel(push: Vector2, seconds: float) -> void:
	if seconds <= 0.0 or not push.is_finite():
		return
	var before := _seen
	_seen = _seen.lerp(push.limit_length(3.0), 1.0 - exp(-seconds / SMOOTH))
	var now := 0.0
	if _seen.length() > FAINT and before.length() > FAINT:
		now = before.angle_to(_seen) / TAU / seconds
	var keeps := 1.0 - exp(-seconds / REMEMBERS)
	circling = lerpf(circling, clampf(now, -8.0, 8.0), keeps)
	effort = lerpf(effort, minf(_seen.length(), 1.0), keeps)


func forget() -> void:
	circling = 0.0
	effort = 0.0
	_seen = Vector2.ZERO
