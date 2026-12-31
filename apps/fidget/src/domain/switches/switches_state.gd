class_name SwitchesState
extends RefCounted
## All six switches at one moment.

enum Event { GOES, LANDS, CATCHES, BOTTOM, CLICKS, OUT }


## One that snaps: `at` runs from -1 (off, shut) over 0, where it holds nothing, to 1.
class Snap:
	var at := -1.0
	var speed := 0.0  # half throws a second
	var home := -1.0  # the side it last lay on
	var free := false  # no finger leads it now
	var pushed := false  # a tap is taking it to the middle
	var turns := 0  # times it went over; the rotary counts its quarter turns

	func copy() -> Snap:
		var next := Snap.new()
		next.at = at
		next.speed = speed
		next.home = home
		next.free = free
		next.pushed = pushed
		next.turns = turns
		return next


## One that is pressed in.
class Plunger:
	var deep := 0.0  # m
	var speed := 0.0
	var pressed := false  # goes on to the bottom even if the finger was quick
	var passed := false  # the catch or the click, on this way down
	var latched := false

	func copy() -> Plunger:
		var next := Plunger.new()
		next.deep = deep
		next.speed = speed
		next.pressed = pressed
		next.passed = passed
		next.latched = latched
		return next


var snaps: Array[Snap] = []
var button := Plunger.new()
var key := Plunger.new()
## What happened in the last step: [Part, Event, how hard 0..1, s into the step].
var events: Array[Array] = []


func _init() -> void:
	for i in SwitchesSpec.SNAPS:
		snaps.append(Snap.new())


func copy() -> SwitchesState:
	var next := SwitchesState.new()
	for i in snaps.size():
		next.snaps[i] = snaps[i].copy()
	next.button = button.copy()
	next.key = key.copy()
	return next


func is_on(part: SwitchesSpec.Part) -> bool:
	return button.latched if part == SwitchesSpec.Part.BUTTON else part < SwitchesSpec.SNAPS and snaps[part].home > 0.0


func is_still() -> bool:
	return snaps.all(func(s: Snap) -> bool: return not s.free and not s.pushed and absf(s.at - s.home) < 0.001) \
			and not button.pressed and button.speed == 0.0 and not key.pressed and key.speed == 0.0 and key.deep == 0.0
