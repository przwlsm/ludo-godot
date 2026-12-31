class_name FeelMotion
extends MotionSensor
## Sensors through the Feel Android plugin: every turn of the gyroscope counted
## at 200 readings a second. The list's order is in MotionReader.kt.

const SIZE := 19

var _feel: Object


func _init(feel: Object) -> void:
	_feel = feel


func read() -> MotionReading:
	var reading := MotionReading.new()
	var v: PackedFloat32Array = _feel.readMotion()
	if v.size() < SIZE:
		return reading
	reading.turn = Vector3(v[0], v[1], v[2])
	var gravity := Vector3(v[6], v[7], v[8])
	if gravity.length() > 1.0:
		reading.gravity = gravity
	reading.push = Vector3(v[9], v[10], v[11])
	reading.jolt = v[12]
	reading.light = v[13]
	reading.near = v[14] > 0.5
	return reading
