class_name MotionSensor
extends RefCounted
## Port: the phone's sensors. This one belongs to a device without any.


func read() -> MotionReading:
	return MotionReading.new()
