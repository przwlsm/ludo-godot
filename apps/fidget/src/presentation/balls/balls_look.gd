class_name BallsLook
extends RefCounted
## How one set of balls looks. Read from the toy's data file, range-checked.

## The ball, the veins or swirl in it, and the tray.
var body := Color("e3e7ec")
var glow := Color("9aa2ac")
var wood := Color("7a4e30")
var metal := 1.0
var clear := 0.0


static func from_dict(data: Dictionary) -> BallsLook:
	var look := BallsLook.new()
	for part: String in ["body", "glow", "wood"]:
		look.set(part, SafeRead.color(data, part, look.get(part)))
	for part: String in ["metal", "clear"]:
		look.set(part, SafeRead.float_in(data, part, look.get(part), 0.0, 1.0))
	return look
