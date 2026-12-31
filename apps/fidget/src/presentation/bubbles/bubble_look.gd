class_name BubbleLook
extends RefCounted
## How one rubber looks. Read from the toy's data file, range-checked.

## The colour runs from `body` at the top over `middle` to `low`.
var body := Color("f4a7b4")
var middle := Color("f7cfa0")
var low := Color("a9cfe0")
var glow := Color("ffffff")
## How far light goes into it, how smooth it is, and whether it glows in the dark.
var clear := 0.35
var gloss := 0.35
var shines := 0.0


static func from_dict(data: Dictionary) -> BubbleLook:
	var look := BubbleLook.new()
	for part: String in ["body", "middle", "low", "glow"]:
		look.set(part, SafeRead.color(data, part, look.get(part)))
	for part: String in ["clear", "gloss", "shines"]:
		look.set(part, SafeRead.float_in(data, part, look.get(part), 0.0, 1.0))
	return look
