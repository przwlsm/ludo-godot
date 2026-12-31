class_name SpinnerFeel
extends RefCounted
## When the spinner bumps, knocks and rattles. Read from the toy's data file.

## Below this spin (rad/s) each passing arm gives a tick.
var tick_below := 15.0
var tick_strength := 0.1
## Never more bumps than this many a second: a motor can't separate them.
var ticks_a_second := 12.0
## A flick this fast (rad/s) gives the full kick; a grab, the full thud.
var full_kick := 70.0
var full_grab := 60.0
## A shake harder than this (m/s2) rattles; full at the second.
var rattle_from := 11.0
var rattle_full := 40.0
## Rooms darker than this (lux) make the lights glow.
var dark_below := 25.0


static func from_dict(data: Dictionary) -> SpinnerFeel:
	var feel := SpinnerFeel.new()
	feel.tick_below = SafeRead.float_in(data, "tickBelow", feel.tick_below, 0.0, 60.0)
	feel.tick_strength = SafeRead.float_in(data, "tickStrength", feel.tick_strength, 0.0, 1.0)
	feel.ticks_a_second = SafeRead.float_in(data, "ticksASecond", feel.ticks_a_second, 1.0, 40.0)
	feel.full_kick = SafeRead.float_in(data, "fullKick", feel.full_kick, 1.0, 500.0)
	feel.full_grab = SafeRead.float_in(data, "fullGrab", feel.full_grab, 1.0, 500.0)
	feel.rattle_from = SafeRead.float_in(data, "rattleFrom", feel.rattle_from, 1.0, 200.0)
	feel.rattle_full = SafeRead.float_in(data, "rattleFull", feel.rattle_full, 2.0, 400.0)
	feel.dark_below = SafeRead.float_in(data, "darkBelow", feel.dark_below, 0.0, 1000.0)
	return feel
