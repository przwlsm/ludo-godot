class_name GodotMotion
extends MotionSensor
## Sensors through the engine, for phones where the Feel plugin isn't there.

var _last_usec := 0


func read() -> MotionReading:
	var reading := MotionReading.new()
	var now := Time.get_ticks_usec()
	var seconds := clampf((now - _last_usec) * 1e-6, 0.0, 0.1) if _last_usec > 0 else 0.0
	_last_usec = now
	reading.turn = Input.get_gyroscope() * seconds
	var pull := Input.get_gravity()
	if pull.length() > 1.0:
		reading.gravity = -pull
		reading.push = Input.get_accelerometer() - pull
		reading.jolt = reading.push.length()
	return reading
