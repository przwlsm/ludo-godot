class_name PenLook
extends RefCounted
## How one pen looks. Read from the toy's data file, range-checked.

## The barrel, what is inside (ink and cam), and the metal trim.
var body := Color("ddebf0")
var glow := Color("2f6bff")
var trim := Color("dde1e6")
var clear := 1.0
var metal := 0.0


static func from_dict(data: Dictionary) -> PenLook:
	var look := PenLook.new()
	for part: String in ["body", "glow", "trim"]:
		look.set(part, SafeRead.color(data, part, look.get(part)))
	for part: String in ["clear", "metal"]:
		look.set(part, SafeRead.float_in(data, part, look.get(part), 0.0, 1.0))
	return look
