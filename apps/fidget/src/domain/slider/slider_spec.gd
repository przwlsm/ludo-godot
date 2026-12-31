class_name SliderSpec
extends RefCounted
## The numbers that make one magnetic slider what it is. SI units. Read from
## data/toys/slider.json, every value range-checked.
##
## Two metal plates. The upper one holds 3 rows of 2 magnets, the lower one 4
## rows of 2, all pulling on each other, with a slippery sheet between them.

const MATERIALS := ["titanium", "flame", "copper", "zirconium"]
const ROWS := 3
const BASE_ROWS := 4
const COLUMNS := 2
## Force between two 6 x 2 mm N52 magnets, 1 mm apart, for every half
## millimetre that one is shifted sideways (N): back towards the other, and down
## onto it. Worked out in docs/slider-plan.md.
const FORCE_STEP := 0.0005
const SIDE: Array[float] = [0.0, 0.742, 1.332, 1.73, 1.957, 2.05, 2.034, 1.93, 1.751, 1.507, 1.208, 0.88, 0.565, 0.316, 0.148, 0.048, -0.008, -0.037, -0.051, -0.055, -0.055, -0.052, -0.048, -0.044, -0.039, -0.035, 0.0]
const DOWN: Array[float] = [4.523, 4.347, 3.898, 3.312, 2.685, 2.066, 1.482, 0.946, 0.468, 0.061, -0.256, -0.461, -0.541, -0.519, -0.447, -0.364, -0.29, -0.228, -0.179, -0.141, -0.112, -0.089, -0.071, -0.057, -0.047, -0.038, 0.0]

## Half a plate, and the distances between magnets along and across it (m).
var half := Vector2(0.01475, 0.02275)
var pitch := 0.010
var across := 0.013
## Metal in the upper plate (m3), and what a cubic metre of it weighs (kg).
var volume := 6.0e-6
var density := 4430.0
## The magnets' strength against the table above.
var strength := 1.0
## Slippery sheet: friction as a share of the pull, and drag (N s/m).
var friction := 0.08
var drag := 1.2
## A thumb is soft: how much it gives (N/m), how it calms (N s/m), and the
## hardest it can push before it slips (N).
var thumb := 4000.0
var thumb_calm := 9.0
var thumb_most := 40.0
## What skin alone can hold back when the plate runs ahead (N).
var thumb_skin := 2.0
## How firmly the pad of a thumb keeps the plate straight (N m for each rad).
var thumb_twist := 0.6
## How far past the last resting place the plate can be pushed (m).
var beyond := 0.003


static func from_dict(data: Dictionary, material: String) -> SliderSpec:
	var spec := SliderSpec.new()
	var shape := _part(data, "shape")
	spec.half.x = SafeRead.float_in(shape, "width", spec.half.x * 2.0, 0.015, 0.06) * 0.5
	spec.half.y = SafeRead.float_in(shape, "length", spec.half.y * 2.0, 0.03, 0.1) * 0.5
	spec.pitch = SafeRead.float_in(shape, "pitch", spec.pitch, 0.007, 0.02)
	spec.across = SafeRead.float_in(shape, "across", spec.across, 0.007, 0.03)
	spec.volume = SafeRead.float_in(shape, "volume", spec.volume, 1e-6, 1e-4)
	var made_of := _part(_part(data, "materials"), material if MATERIALS.has(material) else MATERIALS[0])
	spec.density = SafeRead.float_in(made_of, "density", spec.density, 500.0, 25000.0)
	spec.strength = SafeRead.float_in(made_of, "strength", spec.strength, 0.2, 2.0)
	var glide := _part(data, "glide")
	spec.friction = SafeRead.float_in(glide, "friction", spec.friction, 0.01, 0.6)
	spec.drag = SafeRead.float_in(glide, "drag", spec.drag, 0.0, 20.0)
	var touch := _part(data, "touch")
	spec.thumb = SafeRead.float_in(touch, "thumb", spec.thumb, 500.0, 20000.0)
	spec.thumb_calm = SafeRead.float_in(touch, "thumbCalm", spec.thumb_calm, 0.0, 30.0)
	spec.thumb_most = SafeRead.float_in(touch, "thumbMost", spec.thumb_most, 5.0, 100.0)
	spec.thumb_skin = SafeRead.float_in(touch, "thumbSkin", spec.thumb_skin, 0.0, 40.0)
	spec.thumb_twist = SafeRead.float_in(touch, "thumbTwist", spec.thumb_twist, 0.0, 5.0)
	spec.beyond = SafeRead.float_in(touch, "beyond", spec.beyond, 0.0, 0.01)
	return spec


func mass() -> float:
	return volume * density


## How hard the plate is to twist (kg m2).
func inertia() -> float:
	return mass() * half.length_squared() / 3.0


## How far from the middle the magnets press, on average (m): friction's lever
## against twisting.
func arm() -> float:
	var aside := across * 0.5
	return (2.0 * Vector2(aside, pitch).length() + aside) / 3.0


## Resting place: 0..3 along, -1..1 across.
func seat(along: int, aside := 0) -> Vector2:
	return Vector2(aside * across, (along - (BASE_ROWS - ROWS) * 0.5 - 1.0) * pitch)


## The farthest the plate's middle goes from the middle of the toy.
func farthest() -> Vector2:
	return Vector2(across, seat(BASE_ROWS - 1).y) + Vector2.ONE * beyond


func inside(place: Vector2) -> Vector2:
	var most := farthest()
	return place.clamp(-most, most)


static func _part(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key)
	return value if value is Dictionary else {}
