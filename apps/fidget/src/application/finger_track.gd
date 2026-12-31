class_name FingerTrack
extends RefCounted
## One finger on the glass: where it is on the toy and how fast it goes round.
## Touches arrive at their own rate, not once a frame, so the speed is worked
## out between touches and only drops to zero after a real pause.

const PAUSE := 0.045
## Blends a new speed with the last: one shaky touch doesn't jerk the toy.
const FRESH := 0.7

## Metres from the centre, y up.
var at := Vector2.ZERO
var spin := 0.0
## Lifted: acts once more, so a flick faster than one frame still counts.
var lifted := false

var _waited := 0.0
var _moved := 0.0


func _init(start: Vector2) -> void:
	at = start


func move(to: Vector2) -> void:
	if at.length() > 0.002 and to.length() > 0.002:
		_moved += at.angle_to(to)
	at = to


## Call once a frame, before using `spin`.
func settle(seconds: float) -> void:
	_waited += seconds
	if _moved != 0.0:
		var now := _moved / maxf(_waited, 0.001)
		spin = now if spin == 0.0 else lerpf(spin, now, FRESH)
		_moved = 0.0
		_waited = 0.0
	elif _waited > PAUSE:
		spin = 0.0
