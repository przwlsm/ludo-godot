class_name SliderLook
extends RefCounted
## How one slider looks. Read from the toy's data file, range-checked.

## The upper plate's colour runs from `body` at the top over `middle` to `low`.
var body := Color("b9babd")
var middle := Color("b9babd")
var low := Color("b9babd")
var base := Color("8e9096")
var glow := Color("7be8d0")
## 0 polished, 1 blasted.
var rough := 0.28


static func from_dict(data: Dictionary) -> SliderLook:
	var look := SliderLook.new()
	for part: String in ["body", "middle", "low", "base", "glow"]:
		look.set(part, SafeRead.color(data, part, look.get(part)))
	look.rough = SafeRead.float_in(data, "rough", look.rough, 0.0, 1.0)
	return look
