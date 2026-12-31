class_name SpinnerInput
extends RefCounted
## What acts on the spinner during one step: a finger and the phone's motion.
## Screen axes: x right, y up, z out of the screen towards the player.

## No finger on the glass, a finger on the arms, or on the centre cap.
enum Finger { NONE, ARMS, CAP }

var finger := Finger.NONE
## How fast the finger goes round the centre (rad/s).
var finger_spin := 0.0
## How firmly it presses, 0..1.
var grip := 1.0
## How far the phone turned during this step (rad), about each axis.
var turn := Vector3.ZERO
## Pull on the bearing from gravity and shaking, in g. 1 is a still phone.
var bearing_load := 1.0
## Sideways push on the phone, without gravity (m/s2).
var shove := Vector2.ZERO
## A hand held over the screen.
var hand_over := false


## Which part of the spinner a finger at `at` (metres from the centre) meets.
static func part_at(at: Vector2, spec: SpinnerSpec) -> Finger:
	var far := at.length()
	if far <= spec.cap_radius:
		return Finger.CAP
	return Finger.ARMS if far <= spec.arm_reach * 1.15 else Finger.NONE


## A finger's motion round the centre (rad/s) from its place and speed.
static func spin_of(at: Vector2, velocity: Vector2) -> float:
	var far := maxf(at.length_squared(), 1e-6)
	return at.cross(velocity) / far
