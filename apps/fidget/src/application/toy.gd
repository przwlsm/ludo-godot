class_name Toy
extends RefCounted
## A toy being played with: fingers and sensors go in, its physics moves, and
## what happens comes out as sound and bumps. Every toy extends this one; the
## screens only know this much about them. Places are metres from the middle of
## the toy, y up.

## A hand must stay above the screen this long before it counts; a finger
## passing by doesn't.
const HAND_WAIT := 0.35
## What stays longer is no hand but a thumb, a case or a pocket over the sensor.
const HAND_MOST := 6.0

## How dark the room is, 0..1, and the way the phone leans against its usual pose.
var dark := 0.0
var lean := Vector2.ZERO
## Rooms darker than this (lux) make the lights glow.
var dark_below := 25.0

var _sensor: MotionSensor
var _sound: ToySound
var _haptics: ToyHaptics
var _usual := Vector2.INF
var _since_bump := 1.0
var _hand_for := 0.0
var _near_for := 0.0


func _init(sensor: MotionSensor, sound: ToySound, haptics: ToyHaptics) -> void:
	_sensor = sensor
	_sound = sound
	_haptics = haptics


## Half the width and height the toy needs, in metres.
func reach() -> Vector2:
	return Vector2(0.05, 0.05)


## The same in its well on the home page, where it moves less.
func reach_in_well() -> Vector2:
	return reach()


## Makes it of a material, with the numbers from the toy's data file.
func dress(_data: Dictionary, _material: String) -> void:
	pass


## Goes on from where the same toy was on another screen.
func take_over(other: Toy) -> void:
	dark = other.dark
	lean = other.lean
	_usual = other._usual


## A little life when its screen opens.
func greet() -> void:
	pass


## A finger lands. False when it misses the toy.
func press(_id: int, _at: Vector2) -> bool:
	return false


func move(_id: int, _to: Vector2) -> void:
	pass


func lift(_id: int) -> void:
	pass


## Every finger is gone, e.g. the phone rang.
func let_go() -> void:
	pass


func is_held() -> bool:
	return false


## Nothing moves and nobody touches it.
func is_resting() -> bool:
	return true


## Busy enough that buttons should keep away.
func is_lively() -> bool:
	return is_held()


## What the player may want to know now, "" for nothing.
func advice() -> String:
	return ""


func advance(seconds: float) -> void:
	_since_bump += seconds
	_play(_sensor.read(), seconds)


## On the home page: moves gently by itself, silently.
func show_off(reading: MotionReading, seconds: float) -> void:
	_see_room(reading, seconds)


## One frame of play.
func _play(_reading: MotionReading, _seconds: float) -> void:
	pass


func _hand_above(reading: MotionReading, seconds: float) -> bool:
	_hand_for = _hand_for + seconds if reading.near and not is_held() else 0.0
	_near_for = _near_for + seconds if reading.near else 0.0
	return _hand_for > HAND_WAIT and _near_for < HAND_MOST


## The room's light, and the phone's lean against how it is usually held, so
## the reflections move with the hand but always come back to a good place.
func _see_room(reading: MotionReading, seconds: float) -> void:
	var goal := 0.0
	if reading.light >= 0.0 and dark_below > 0.0:
		goal = clampf(1.0 - reading.light / dark_below, 0.0, 1.0)
	dark = lerpf(dark, goal, 1.0 - exp(-seconds * 1.5))
	var now := Vector2(reading.gravity.x, reading.gravity.y) / 9.81
	if _usual == Vector2.INF:
		_usual = now
	_usual = _usual.lerp(now, 1.0 - exp(-seconds / 5.0))
	lean = lean.lerp((now - _usual).limit_length(0.7), 1.0 - exp(-seconds * 14.0))


func _knock(heard: float, felt: float, side := 0.0) -> void:
	_sound.strike(heard, side)
	_bump(felt)


func _bump(strength: float) -> void:
	_since_bump = 0.0
	_haptics.bump(strength)


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
