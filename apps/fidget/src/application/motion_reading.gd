class_name MotionReading
extends RefCounted
## What the phone's sensors say, on the screen's axes: x right, y up, z out of
## the screen. The start values are a phone lying still, so a phone without a
## sensor simply behaves as if nothing happens there.

## Turned since the last reading (rad).
var turn := Vector3.ZERO
## Which way is up, as gravity pushes back on the phone (m/s2).
var gravity := Vector3(0.0, 0.0, 9.81)
## Push on the phone without gravity (m/s2), and the hardest since last time.
var push := Vector3.ZERO
var jolt := 0.0
## Light in the room (lux), -1 when unknown.
var light := -1.0
## Something close to the screen.
var near := false
